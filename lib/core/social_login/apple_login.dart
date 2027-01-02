import 'package:sedae_budget/core/social_login/social_login.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';

/// Apple 로그인. 서버가 한 번 바꿔 쓰는 authorization code를 준다(탈퇴할 때 연결을 끊으려면 id_token으로는 안 된다).
class AppleLogin implements SocialLogin {
  const AppleLogin();

  @override
  Future<String?> signIn() async {
    try {
      // 이름과 이메일은 쓰지 않으므로 묻지 않는다.
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: const [],
      );
      return credential.authorizationCode;
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null;
      rethrow;
    }
  }
}
