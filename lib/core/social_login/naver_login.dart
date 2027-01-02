import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sedae_budget/core/social_login/social_login.dart';
import 'package:sedae_budget/core/social_login/via_other_app.dart';
import 'package:url_launcher/url_launcher.dart';

/// 네이버 로그인. 네이버 SDK는 id_token을 주지 않으므로 refresh token을 준다.
///
/// 네이버 공식 SDK를 앱의 네이티브 코드(`NaverLogin.kt`·`NaverLogin.swift`)가 직접 부른다.
/// 널리 쓰는 플러그인(flutter_naver_login 2.2.0)은 AGP 9의 내장 Kotlin으로 빌드되지 않는다.
class NaverLogin implements SocialLogin {
  const NaverLogin({
    this.clientId = const String.fromEnvironment('NAVER_CLIENT_ID'),
    this.clientSecret = const String.fromEnvironment('NAVER_CLIENT_SECRET'),
    this.canOpen = canLaunchUrl,
  });

  final String clientId;
  final String clientSecret;
  final Future<bool> Function(Uri url) canOpen;

  static const _channel = MethodChannel('sedae_budget/naver_login');

  @override
  Future<String?> signIn() async {
    final keys = {
      'clientId': requireKey('NAVER_CLIENT_ID', clientId),
      'clientSecret': requireKey('NAVER_CLIENT_SECRET', clientSecret),
      'appName': '세대 가계부',
    };
    // SDK는 네이버 앱이 있으면 그 앱으로, 없으면 웹 창으로 로그인한다. 웹 창은 닫으면 답한다.
    final viaApp =
        defaultTargetPlatform == TargetPlatform.iOS &&
        await canOpen(Uri.parse('naversearchthirdlogin://'));
    final answer = _channel.invokeMethod<String>('signIn', keys);
    return viaApp ? viaOtherApp(answer) : answer;
  }
}
