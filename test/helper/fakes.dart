import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/core/ads/index.dart';
import 'package:sedae_budget/core/app_config/remote_config.dart';
import 'package:sedae_budget/core/local_storage/theme_mode_store.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/budget/ledger.view_model.dart';
import 'package:sedae_budget/presentation/page/initial/app_status.view_model.dart';
import 'package:sedae_budget/presentation/service/ad_provider.dart';
import 'package:sedae_budget/presentation/service/app_container.dart';
import 'package:sedae_budget/presentation/service/dependency_provider.dart';
import 'package:sedae_budget/presentation/service/theme_mode_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'stub_server.dart';

export 'app_tester.dart';
export 'stub_server.dart';

/// 광고 SDK 없이 호출 횟수만 기록하는 fake. 배너는 [banner]의 결과(기본은 실패 null),
/// 앱 오프닝 광고는 [appOpen]의 결과를 따르고, [closed]가 끝날 때 닫힌다(기본은 바로).
class FakeAdService implements AdService {
  FakeAdService({
    Future<bool>? appOpen,
    Future<LoadedBanner?>? banner,
    Future<void>? closed,
  }) : _appOpen = appOpen,
       _closed = closed,
       _banner = banner ?? Future.value();

  final Future<bool>? _appOpen;
  final Future<void>? _closed;
  final Future<LoadedBanner?> _banner;
  int loadBannerCalls = 0;
  int loadAppOpenCalls = 0;
  int showAppOpenCalls = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<LoadedBanner?> loadBanner() {
    loadBannerCalls++;
    return _banner;
  }

  @override
  Future<bool> loadAppOpen() async {
    loadAppOpenCalls++;
    return await _appOpen ?? true;
  }

  @override
  Future<void> showAppOpen() async {
    showAppOpenCalls++;
    await _closed;
  }
}

/// 점검·업데이트 판정 재료 fake. 기본은 원격 정보 없음(= 쓸 수 있음).
class FakeAppStatusSource implements AppStatusSource {
  FakeAppStatusSource({this.info, this.build = 1});

  final AppInitialInfo? info;
  final int? build;
  final updates = StreamController<AppInitialInfo>.broadcast();

  @override
  Future<AppInitialInfo?> fetchInitialInfo() async => info;

  @override
  Stream<AppInitialInfo> get initialInfoUpdates => updates.stream;

  @override
  Future<int?> currentBuild() async => build;
}

/// 테스트가 정한 시계로 오늘을 읽는 보고 있는 달.
class _ClockedMonth extends SelectedMonthNotifier {
  _ClockedMonth(this._clock);

  final DateTime Function() _clock;

  @override
  DateTime get today => _clock();
}

/// 비어 있는 테마 모드 저장소(SharedPreferences mock). 고른 적이 없으니 시스템 모드다.
Future<ThemeModeStore> fakeThemeModeStore() async {
  SharedPreferences.setMockInitialValues({});
  return ThemeModeStore(await SharedPreferences.getInstance());
}

/// 테스트용 ProviderContainer. 앱과 같은 [appContainer]로 만들어 같은 정책(재시도 등)으로 돈다.
/// 서버는 [server](Stub, 기본은 로그인 전의 빈 서버)이고, 서버 밖의 재료(광고·원격 설정·테마 저장소·앱 종료)만 fake로 바꾼다.
/// 광고는 기본으로 [FakeAdService](배너 없음)다. 앱 오프닝 광고 정책·테마 저장소는 SharedPreferences를 기다려야 만들 수 있어,
/// 그것을 읽는 설정 화면의 테스트는 [fakeThemeModeStore]를 넘기고, 앱 전체를 켜는 테스트는 [fakeAppContainer]를 쓴다.
///
/// 오늘이 바뀌는 상황은 [clock]으로 만든다(기본은 기기 시계).
///
/// 전역 get_it을 등록·reset하는 대신 의존성 seam(`service/*_provider.dart`)을 override한다.
/// 테스트가 끝나면 스스로 dispose한다.
ProviderContainer fakeContainer({
  StubServer? server,
  AdService? adService,
  LaunchAd? launchAd,
  AppStatusSource? appStatusSource,
  ThemeModeStore? themeModeStore,
  void Function()? exitApp,
  DateTime Function()? clock,
}) {
  final s = server ?? StubServer();
  final container = appContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(s.auth),
      userProfileRepositoryProvider.overrideWithValue(s.profiles),
      transactionRepositoryProvider.overrideWithValue(s.transactions),
      categoryRepositoryProvider.overrideWithValue(s.categories),
      peerStatsRepositoryProvider.overrideWithValue(s.peerStats),
      adServiceProvider.overrideWithValue(adService ?? FakeAdService()),
      if (launchAd != null) launchAdProvider.overrideWithValue(launchAd),
      appStatusSourceProvider.overrideWithValue(
        appStatusSource ?? FakeAppStatusSource(),
      ),
      if (themeModeStore != null)
        themeModeStoreProvider.overrideWithValue(themeModeStore),
      if (clock != null)
        selectedMonthProvider.overrideWith(() => _ClockedMonth(clock)),
      // 테스트가 점검 안내를 확인해도 테스트 프로세스가 끝나지 않게 한다.
      appExitProvider.overrideWithValue(exitApp ?? () {}),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

/// 앱 전체를 켜는 테스트(`tester.bootApp`)의 컨테이너. [fakeContainer]에 SharedPreferences를 기다려야 하는 재료
/// (앱 오프닝 광고 정책·테마 저장소)까지 채운다. [themeMode]는 전에 고른 테마, [launches]는 전에 앱을 켠 횟수다.
Future<ProviderContainer> fakeAppContainer({
  StubServer? server,
  FakeAdService? adService,
  AppStatusSource? appStatusSource,
  void Function()? exitApp,
  ThemeMode themeMode = ThemeMode.light,
  int launches = 0,
  DateTime Function()? clock,
}) async {
  SharedPreferences.setMockInitialValues({LaunchAd.prefsKey: launches});
  final prefs = await SharedPreferences.getInstance();
  final themeModeStore = ThemeModeStore(prefs);
  await themeModeStore.write(themeMode);
  final ads = adService ?? FakeAdService();
  return fakeContainer(
    server: server,
    adService: ads,
    launchAd: LaunchAd(prefs, ads),
    appStatusSource: appStatusSource,
    themeModeStore: themeModeStore,
    exitApp: exitApp,
    clock: clock,
  );
}
