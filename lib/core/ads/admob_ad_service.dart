import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:sedae_budget/core/ads/ad_service.dart';
import 'package:sedae_budget/core/ads/ad_unit_ids.dart';
import 'package:sedae_budget/core/util/logger/custom_logger.dart';

final _logger = CustomLogger.create(tag: 'AdMob');

/// google_mobile_ads 구현. 로드 전에 초기화가 끝나 있도록 [initialize]를 안에서 기다린다.
class AdMobAdService implements AdService {
  Future<void>? _initialized;
  AppOpenAd? _appOpen;

  @override
  Future<void> initialize() => _initialized ??= _initialize();

  Future<void> _initialize() async {
    try {
      await MobileAds.instance.initialize();
    } catch (e, s) {
      _logger.w('MobileAds 초기화 실패: $e', stackTrace: s);
    }
  }

  @override
  Future<LoadedBanner?> loadBanner() async {
    await initialize();
    final loaded = Completer<bool>();
    final ad = BannerAd(
      adUnitId: AdUnitIds.banner,
      size: AdSize.largeBanner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => loaded.complete(true),
        onAdFailedToLoad: (_, err) {
          _logger.w('배너 로드 실패: $err');
          loaded.complete(false);
        },
      ),
    );
    try {
      await ad.load();
    } catch (e, s) {
      _logger.w('배너 로드 예외: $e', stackTrace: s);
      if (!loaded.isCompleted) loaded.complete(false);
    }
    if (await loaded.future) {
      return LoadedBanner(
        width: ad.size.width,
        height: ad.size.height,
        view: AdWidget(ad: ad),
        dispose: ad.dispose,
      );
    }
    await _dispose(ad);
    return null;
  }

  @override
  Future<bool> loadAppOpen() async {
    if (AdUnitIds.appOpen.isEmpty) return false;
    await initialize();
    final previous = _appOpen;
    _appOpen = null;
    if (previous != null) await _dispose(previous);

    final loaded = Completer<bool>();
    try {
      await AppOpenAd.load(
        adUnitId: AdUnitIds.appOpen,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            _appOpen = ad;
            loaded.complete(true);
          },
          onAdFailedToLoad: (err) {
            _logger.w('앱 오프닝 광고 로드 실패: $err');
            loaded.complete(false);
          },
        ),
      );
    } catch (e, s) {
      _logger.w('앱 오프닝 광고 로드 예외: $e', stackTrace: s);
      if (!loaded.isCompleted) loaded.complete(false);
    }
    return loaded.future;
  }

  @override
  Future<void> showAppOpen() async {
    final ad = _appOpen;
    if (ad == null) return;
    _appOpen = null;
    final shown = Completer<void>();
    final closed = Completer<void>();
    void done(Completer<void> c) {
      if (!c.isCompleted) c.complete();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => done(shown),
      onAdDismissedFullScreenContent: (_) => done(closed),
      onAdFailedToShowFullScreenContent: (_, err) {
        _logger.w('앱 오프닝 광고 표시 실패: $err');
        done(shown);
        done(closed);
      },
    );
    try {
      await ad.show();
      // 띄울 화면이 없으면 SDK는 띄우지도 알리지도 않는다. 그때 시작 화면에 갇히지 않게 한다.
      // 느린 기기에서 늦게 뜬 광고가 홈을 덮지 않도록 넉넉히 기다린다.
      await shown.future.timeout(const Duration(seconds: 5));
      await closed.future;
    } catch (e, s) {
      _logger.w('앱 오프닝 광고 표시 예외: $e', stackTrace: s);
    }
    await _dispose(ad);
  }

  Future<void> _dispose(Ad ad) async {
    try {
      await ad.dispose();
    } catch (_) {
      // 플러그인이 없는 환경(web/테스트)에서는 dispose도 실패한다. 무시.
    }
  }
}
