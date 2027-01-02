import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/core/social_login/index.dart';
import 'package:sign_in_with_apple_platform_interface/sign_in_with_apple_platform_interface.dart';

class _Platform extends SignInWithApplePlatform {
  List<AppleIDAuthorizationScopes>? scopes;
  AuthorizationErrorCode? failure;

  @override
  Future<AuthorizationCredentialAppleID> getAppleIDCredential({
    required List<AppleIDAuthorizationScopes> scopes,
    WebAuthenticationOptions? webAuthenticationOptions,
    String? nonce,
    String? state,
  }) async {
    this.scopes = scopes;
    if (failure case final code?) {
      throw SignInWithAppleAuthorizationException(code: code, message: '');
    }
    return const AuthorizationCredentialAppleID(
      userIdentifier: 'u',
      givenName: null,
      familyName: null,
      authorizationCode: 'code',
      email: null,
      identityToken: 'id',
      state: null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Platform platform;

  setUp(() => SignInWithApplePlatform.instance = platform = _Platform());

  test('서버가 바꿀 authorization code를 받는다. 이름과 이메일은 묻지 않는다', () async {
    expect(await const AppleLogin().signIn(), 'code');
    expect(platform.scopes, isEmpty);
  });

  test('그만두면 null, 그 밖의 실패는 던진다', () async {
    platform.failure = AuthorizationErrorCode.canceled;
    expect(await const AppleLogin().signIn(), isNull);
    platform.failure = AuthorizationErrorCode.failed;
    await expectLater(
      const AppleLogin().signIn(),
      throwsA(isA<SignInWithAppleAuthorizationException>()),
    );
  });
}
