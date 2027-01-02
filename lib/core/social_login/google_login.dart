import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sedae_budget/core/social_login/social_login.dart';
import 'package:sedae_budget/core/util/logger/custom_logger.dart';

final _logger = CustomLogger.create(tag: 'google');

/// Google 로그인. 서버(웹 클라이언트)에 줄 id_token을 준다.
class GoogleLogin implements SocialLogin {
  GoogleLogin({
    this.serverClientId = const String.fromEnvironment(
      'GOOGLE_SERVER_CLIENT_ID',
    ),
    this.iosClientId = const String.fromEnvironment('GOOGLE_IOS_CLIENT_ID'),
    this.iosScheme = const String.fromEnvironment(
      'GOOGLE_IOS_REVERSED_CLIENT_ID',
    ),
  });

  final String serverClientId;
  final String iosClientId;
  final String iosScheme;

  bool _ready = false;

  @override
  Future<String?> signIn() async {
    if (!_ready) {
      await _start();
      _ready = true;
    }
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken ??
          (throw StateError('Google이 id_token을 주지 않았어요.'));
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) rethrow;
      // Android는 콘솔 등록이 틀려도(서명 지문 등) 취소로 알린다. 그때 까닭을 볼 수 있게 남긴다.
      _logger.w('Google 로그인을 그만뒀어요: ${e.description}');
      return null;
    }
  }

  /// SDK는 한 번만 준비할 수 있다. Android는 앱의 서명으로 알아보므로 iOS에서만 앱의 ID를 넘긴다.
  Future<void> _start() {
    final server = requireKey('GOOGLE_SERVER_CLIENT_ID', serverClientId);
    String? ios;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      ios = requireKey('GOOGLE_IOS_CLIENT_ID', iosClientId);
      // Info.plist의 URL scheme이다. 비었으면 SDK가 앱을 죽인다.
      requireKey('GOOGLE_IOS_REVERSED_CLIENT_ID', iosScheme);
    }
    return GoogleSignIn.instance.initialize(
      clientId: ios,
      serverClientId: server,
    );
  }
}
