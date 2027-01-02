import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:sedae_budget/core/social_login/social_login.dart';
import 'package:sedae_budget/core/social_login/via_other_app.dart';

/// 카카오 로그인. id_token을 준다.
class KakaoLogin implements SocialLogin {
  const KakaoLogin({
    this.appKey = const String.fromEnvironment('KAKAO_NATIVE_APP_KEY'),
    this.api = _api,
    this.start = _start,
    this.forget = _forget,
    this.talkInstalled = isKakaoTalkInstalled,
  });

  final String appKey;
  final UserApi Function() api;
  final Future<void> Function(String appKey) start;

  /// SDK가 기기에 남긴 토큰을 지운다.
  final Future<void> Function() forget;
  final Future<bool> Function() talkInstalled;

  static UserApi _api() => UserApi.instance;
  static Future<void> _start(String key) => KakaoSdk.init(nativeAppKey: key);
  static Future<void> _forget() =>
      TokenManagerProvider.instance.manager.clear();

  @override
  Future<String?> signIn() async {
    await start(requireKey('KAKAO_NATIVE_APP_KEY', appKey));
    final OAuthToken? token;
    try {
      token = await _signIn();
    } catch (e) {
      if (_isCanceled(e)) return null;
      rethrow;
    }
    if (token == null) return null;
    await forget(); // 토큰은 서버만 쓴다
    return token.idToken ??
        (throw StateError(
          '카카오가 id_token을 주지 않았어요. 콘솔에서 OpenID Connect를 켜 주세요.',
        ));
  }

  Future<OAuthToken?> _signIn() async {
    if (await talkInstalled()) {
      try {
        final answer = api().loginWithKakaoTalk();
        // Android에서는 그냥 돌아와도 SDK가 그만뒀다고 답한다.
        return defaultTargetPlatform == TargetPlatform.iOS
            ? await viaOtherApp(answer)
            : await answer;
      } catch (e) {
        // 카카오톡에 로그인한 계정이 없는 등 카카오톡으로 안 되면 카카오계정으로 이어 간다.
        if (_isCanceled(e)) rethrow;
      }
    }
    return api().loginWithKakaoAccount();
  }

  /// 로그인 창을 닫았거나, 동의 화면에서 취소했다.
  static bool _isCanceled(Object e) =>
      e is PlatformException && e.code == 'CANCELED' ||
      e is KakaoAuthException && e.error == AuthErrorCause.accessDenied;
}
