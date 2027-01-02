import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:sedae_budget/core/social_login/index.dart';

class _Platform extends GoogleSignInPlatform {
  final inits = <InitParameters>[];
  String? idToken = 'id-token';
  GoogleSignInException? failure;
  Exception? initFailure;

  @override
  Future<void> init(InitParameters params) async {
    if (initFailure case final failure?) throw failure;
    inits.add(params);
  }

  @override
  Future<AuthenticationResults> authenticate(AuthenticateParameters _) async {
    if (failure case final failure?) throw failure;
    return AuthenticationResults(
      user: const GoogleSignInUserData(email: 'a@b.c', id: '1'),
      authenticationTokens: AuthenticationTokenData(idToken: idToken),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Platform platform;

  setUp(() => GoogleSignInPlatform.instance = platform = _Platform());
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  GoogleLogin login({
    String server = 'web',
    String ios = 'ios',
    String scheme = 'x.ios',
  }) =>
      GoogleLogin(serverClientId: server, iosClientId: ios, iosScheme: scheme);

  test('서버(웹 클라이언트)에 줄 id_token을 받는다. 준비는 한 번만 한다', () async {
    final google = login();
    expect(await google.signIn(), 'id-token');
    expect(await google.signIn(), 'id-token');
    expect(platform.inits.single.serverClientId, 'web');
    expect(platform.inits.single.clientId, isNull); // Android는 서명으로 알아본다
  });

  test('준비에 실패하면 다음에 누를 때 다시 준비한다', () async {
    final google = login();
    platform.initFailure = Exception('Google Play 서비스가 답하지 않음');
    await expectLater(google.signIn(), throwsException);
    platform.initFailure = null;
    expect(await google.signIn(), 'id-token');
    expect(platform.inits, hasLength(1));
  });

  test('iOS에서는 iOS 클라이언트 ID도 넘긴다', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await login().signIn();
    expect(platform.inits.single.clientId, 'ios');
  });

  test('그만두면 null, 그 밖의 실패와 빈 토큰은 던진다', () async {
    platform.failure = const GoogleSignInException(
      code: GoogleSignInExceptionCode.canceled,
    );
    expect(await login().signIn(), isNull);
    platform.failure = const GoogleSignInException(
      code: GoogleSignInExceptionCode.clientConfigurationError,
    );
    await expectLater(login().signIn(), throwsA(platform.failure));
    platform
      ..failure = null
      ..idToken = null;
    await expectLater(login().signIn(), throwsStateError);
  });

  test('키가 없으면 SDK를 부르지 않는다', () async {
    await expectLater(login(server: '').signIn(), throwsStateError);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await expectLater(login(ios: '').signIn(), throwsStateError);
    await expectLater(login(scheme: '').signIn(), throwsStateError);
    expect(platform.inits, isEmpty);
  });
}
