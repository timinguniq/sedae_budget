import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/core/ads/index.dart';
import 'package:sedae_budget/core/app_config/remote_config.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/initial/splash.page.dart';
import 'package:sedae_budget/presentation/page/login/login.page.dart';
import 'package:sedae_budget/presentation/page/login/login.view_model.dart';
import 'package:sedae_budget/presentation/page/main/main_shell.dart';
import 'package:sedae_budget/presentation/page/onboarding/profile.view_model.dart';
import 'package:sedae_budget/presentation/route/custom_route.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helper/fakes.dart';

const _profile = UserProfile(
  ageGroup: AgeGroup.thirties,
  monthlyIncome: 3000000,
);

void main() {
  late FakeAdService ads;

  setUp(() => ads = FakeAdService());

  /// [server](기본은 프로필까지 마친 kakao 사용자)로 앱을 켠다. [launches]는 전에 켠 횟수다.
  Future<ProviderContainer> boot(
    WidgetTester t, {
    StubServer? server,
    int launches = 4,
    AppStatusSource? appStatusSource,
    void Function()? exitApp,
    bool staysOnSplash = false,
  }) async {
    final container = await fakeAppContainer(
      server: server ?? await t.seedServer(profile: _profile),
      adService: ads,
      appStatusSource: appStatusSource,
      exitApp: exitApp,
      launches: launches,
    );
    await t.bootApp(container, staysOnSplash: staysOnSplash);
    return container;
  }

  Future<int?> launchCount() async =>
      (await SharedPreferences.getInstance()).getInt(LaunchAd.prefsKey);

  testWidgets('4번 켠 뒤(5번째 실행) → 앱 오프닝 광고를 띄우고 카운트를 0으로', (t) async {
    await boot(t);
    expect(find.byType(MainShell), findsOneWidget);
    expect(ads.showAppOpenCalls, 1);
    expect(await launchCount(), 0);
  });

  // 앱 오프닝 광고는 시작 화면 위에서만 띄울 수 있다(AdMob 정책). 홈이 보인 뒤에 띄우면 안 된다.
  testWidgets('광고는 스플래시 위에 뜨고, 닫아야 홈으로 간다', (t) async {
    final closed = Completer<void>();
    ads = FakeAdService(closed: closed.future);
    await boot(t, staysOnSplash: true);
    await t.pump(const Duration(seconds: 1));
    expect(ads.showAppOpenCalls, 1);
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);

    closed.complete();
    await t.settle();
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('광고를 3초 안에 받지 못하면 띄우지 않고 홈으로 간다', (t) async {
    final load = Completer<bool>();
    ads = FakeAdService(appOpen: load.future);
    await boot(t, staysOnSplash: true);
    await t.pump(const Duration(milliseconds: 2500)); // 스플래시가 끝나고 2.9초
    await t.pump();
    expect(find.byType(MainShell), findsNothing);
    await t.pump(const Duration(milliseconds: 200));
    await t.pump();
    expect(find.byType(MainShell), findsOneWidget);

    load.complete(true); // 홈에 간 뒤에 받았다
    await t.settle();
    expect(ads.showAppOpenCalls, 0);
  });

  // 이전에는 가드가 로그인·온보딩으로 보내도 그 화면 위에 앱 오프닝 광고를 띄웠다.
  // 홈에 닿지 않는 실행이면 그 실행에는 광고를 띄우지 않는다(카운트는 이미 0으로 돌아갔다).
  for (final (name, seed) in [
    ('로그아웃', (WidgetTester t) => t.seedServer(provider: null)),
    ('프로필 필요', (WidgetTester t) => t.seedServer()),
    (
      '연결 안 됨',
      (WidgetTester t) async =>
          (await t.seedServer(profile: _profile))..faults.fail('GET', '/v1/me'),
    ),
  ]) {
    testWidgets('5번째 실행이어도 $name 상태면 앱 오프닝 광고를 띄우지 않는다', (t) async {
      await boot(t, server: await seed(t));
      expect(ads.showAppOpenCalls, 0);
      expect(await launchCount(), 0);
    });
  }

  // 광고를 받는 동안 세션이 끝나면(401·로그아웃) 홈이 아니라 로그인 화면으로 가므로 띄우지 않는다.
  testWidgets('5번째 실행에서 광고를 로드하는 동안 세션이 끝나면 앱 오프닝 광고를 띄우지 않는다', (t) async {
    final load = Completer<bool>();
    ads = FakeAdService(appOpen: load.future);
    final server = await t.seedServer(profile: _profile);
    final c = await boot(t, server: server, staysOnSplash: true);
    expect(c.read(sessionGateProvider), SessionGate.ready);

    await t.untilDone(server.expireSession()); // 서버가 저장된 토큰을 거부(401) → 로그아웃
    await t.pump();
    expect(c.read(sessionGateProvider), SessionGate.signedOut);

    load.complete(true); // 이제야 로드가 끝났다
    await t.settle();
    expect(ads.showAppOpenCalls, 0);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  // 스플래시가 끝날 때 홈으로 가지 않은 실행(로그인 화면 등)은, 로드를 기다리는 동안 로그인해 준비됨이 돼도 띄우지 않는다.
  testWidgets('5번째 실행에서 로그아웃 상태였으면 광고를 로드하는 동안 준비됨이 돼도 띄우지 않는다', (t) async {
    final load = Completer<bool>();
    ads = FakeAdService(appOpen: load.future);
    final c = await boot(t, server: await t.seedServer(provider: null));
    expect(c.read(sessionGateProvider), SessionGate.signedOut);

    await t.untilDone(c.read(authProvider.notifier).signIn(AuthProvider.kakao));
    await t.untilDone(c.read(userProfileProvider.notifier).save(_profile));
    expect(c.read(sessionGateProvider), SessionGate.ready);

    load.complete(true);
    await t.settle();
    expect(ads.showAppOpenCalls, 0);
  });

  testWidgets('5번째가 아니면 앱 오프닝 광고를 띄우지 않는다', (t) async {
    await boot(t, launches: 0);
    expect(find.byType(MainShell), findsOneWidget);
    expect(ads.loadAppOpenCalls, 0);
    expect(ads.showAppOpenCalls, 0);
    expect(await launchCount(), 1);
  });

  // 점검 중이면 세션·광고로 넘어가지 않고, 확인하면 앱을 끝낸다.
  testWidgets('점검 중이면 스플래시에서 안내하고, 확인하면 이동 없이 앱을 끝낸다', (t) async {
    var exited = 0;
    const maintenance = AppInitialInfo(
      android: AppVersion(
        releaseVersion: 1,
        minimumAvailableVersion: 1,
        link: 'a',
      ),
      ios: AppVersion(releaseVersion: 1, minimumAvailableVersion: 1, link: 'i'),
      serviceStatus: AppServiceStatus(
        available: false,
        noticeTitle: '점검 중이에요',
        noticeContent: '곧 돌아올게요',
      ),
    );
    await boot(
      t,
      appStatusSource: FakeAppStatusSource(info: maintenance),
      exitApp: () => exited++,
      staysOnSplash: true,
    );
    expect(find.text('점검 중이에요'), findsOneWidget);

    await t.tap(find.text('확인'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));

    expect(exited, 1);
    expect(find.byType(MainShell), findsNothing);
    expect(ads.showAppOpenCalls, 0);
  });
}
