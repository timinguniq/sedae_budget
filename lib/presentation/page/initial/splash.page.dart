import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sedae_budget/presentation/page/onboarding/profile.view_model.dart';
import 'package:sedae_budget/presentation/presentation.dart';
import 'package:sedae_budget/theme/theme.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  static const _animationTime = 2000;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(appInitialize()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultLayout(
      backgroundColor: context.color.background.normal,
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const LottieAsset(
                  CLotties.splashIcon,
                  width: 134,
                  height: 134,
                  repeat: false,
                ),
                const SizedBox(height: 28),
                Text(
                  '세대 가계부',
                  style: context.typo.w800(
                    24,
                    letterSpacing: -0.6,
                    color: context.color.label.normal,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  '내 또래는 얼마나 쓸까?',
                  style: context.typo.w600(
                    12,
                    color: context.color.label.assistive,
                  ),
                ),
              ],
            ),
          ),
          const Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: EdgeInsets.only(bottom: 46),
              child: LottieAsset(CLotties.splashLoadingDots, height: 20),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> appInitialize() async {
    // 실행 횟수를 세고, N번째면 스플래시 동안 앱 오프닝 광고를 받는다.
    final launchAd = ref.read(launchAdProvider);
    await launchAd.onAppLaunched();
    final appStatus = ref.read(appStatusProvider.future); // 브랜딩과 함께 점검·업데이트 판정
    await Future.delayed(const Duration(milliseconds: _animationTime));
    // 점검·강제 업데이트면 안내하고 끝낸다(선택 업데이트는 닫고 계속).
    final status = await appStatus;
    if (!mounted) return;
    if (!await showAppStatusDialog(
      context,
      status,
      exitApp: ref.read(appExitProvider),
    )) {
      return;
    }
    // 세션 확인(인증 → 프로필)이 끝날 때까지 기다린다. 실패해도 확인은 끝난 것이다.
    try {
      await ref.read(userProfileProvider.future);
    } catch (_) {
      // 실패도 행선지가 있다(연결 안 됨 화면).
    }
    if (!mounted) return;
    // 앱 오프닝 광고는 이 화면 위에서만 띄우고, 닫으면 이동한다(홈이 보인 뒤에 띄우면 AdMob 정책에 어긋난다).
    // 홈으로 갈 때(세션 준비됨)만, 광고를 받기를 기다린 뒤에도 준비됨일 때만 띄운다. 아니면 이번 실행에는 띄우지 않는다.
    // 받은 광고는 쓰이지 않은 채 광고 서비스에 남고(다음 로드가 정리한다), 다음 N번째 실행에 다시 띄운다.
    bool sessionReady() =>
        mounted && ref.read(sessionGateProvider) == SessionGate.ready;
    if (sessionReady()) await launchAd.showIfDue(stillWanted: sessionReady);
    if (!mounted) return;
    // 어디로 갈지(로그인·온보딩·연결 안 됨·홈)는 전역 가드(sessionRedirect)가 정한다.
    context.goHome();
  }
}
