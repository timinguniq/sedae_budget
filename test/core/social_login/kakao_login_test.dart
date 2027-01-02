import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kakao_flutter_sdk_user/kakao_flutter_sdk_user.dart';
import 'package:sedae_budget/core/social_login/index.dart';

import '../../helper/app_lifecycle.dart';

/// 로그인 방법마다 정해 둔 답을 주는 카카오 SDK.
class _Api implements UserApi {
  final asked = <String>[];
  Future<OAuthToken> Function() talk = () async => _token('talk');
  Future<OAuthToken> Function() account = () async => _token('account');

  @override
  Future<OAuthToken> loginWithKakaoTalk({
    List<String>? channelPublicIds,
    List<String>? serviceTerms,
    String? nonce,
  }) {
    asked.add('talk');
    return talk();
  }

  @override
  Future<OAuthToken> loginWithKakaoAccount({
    List<Prompt>? prompts,
    List<String>? channelPublicIds,
    List<String>? serviceTerms,
    String? loginHint,
    String? nonce,
  }) {
    asked.add('account');
    return account();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OAuthToken _token(String? idToken) => OAuthToken(
  'access',
  DateTime(2100),
  'refresh',
  null,
  null,
  idToken: idToken,
);

Future<OAuthToken> _canceled() =>
    throw PlatformException(code: 'CANCELED', message: 'User canceled login.');

void main() {
  late _Api api;
  var forgotten = 0;
  final started = <String>[];

  KakaoLogin login({bool talk = false, String key = 'key'}) => KakaoLogin(
    appKey: key,
    api: () => api,
    start: (key) async => started.add(key),
    forget: () async => forgotten++,
    talkInstalled: () async => talk,
  );

  setUp(() {
    api = _Api();
    started.clear();
    forgotten = 0;
  });

  test('카카오톡이 있으면 카카오톡으로, 없으면 카카오계정으로 로그인한다', () async {
    expect(await login(talk: true).signIn(), 'talk');
    expect(api.asked, ['talk']);
    expect(await login().signIn(), 'account');
    expect(api.asked, ['talk', 'account']);
    expect(started, ['key', 'key']);
  });

  test('SDK가 기기에 남긴 토큰은 지운다', () async {
    await login().signIn();
    expect(forgotten, 1);
  });

  test('카카오톡으로 안 되면(로그인한 계정이 없는 등) 카카오계정으로 이어 간다', () async {
    api.talk = () => throw PlatformException(code: 'NotSupportError');
    expect(await login(talk: true).signIn(), 'account');
    expect(api.asked, ['talk', 'account']);
  });

  test('어디서 그만두든 null이다', () async {
    api.talk = _canceled;
    expect(await login(talk: true).signIn(), isNull);
    expect(api.asked, ['talk'], reason: '그만뒀으면 카카오계정 창을 띄우지 않는다');

    api.talk = () =>
        throw KakaoAuthException(AuthErrorCause.accessDenied, '동의 화면에서 취소');
    expect(await login(talk: true).signIn(), isNull);

    api.account = _canceled;
    expect(await login().signIn(), isNull);
  });

  test('그 밖의 실패와 빈 id_token은 던진다', () async {
    api.account = () =>
        throw KakaoAuthException(AuthErrorCause.misconfigured, '키 해시가 다르다');
    await expectLater(login().signIn(), throwsA(isA<KakaoAuthException>()));

    api.account = () async => _token(null); // 콘솔에서 OpenID Connect가 꺼져 있다
    await expectLater(login().signIn(), throwsStateError);
  });

  test('키가 없으면 SDK를 부르지 않는다', () async {
    await expectLater(login(key: '').signIn(), throwsStateError);
    expect(started, isEmpty);
    expect(api.asked, isEmpty);
  });

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('${platform.name}: 카카오톡에서 그냥 돌아온 뒤 5초', (t) async {
      debugDefaultTargetPlatformOverride = platform;
      final talk = Completer<OAuthToken>();
      api.talk = () => talk.future;
      var done = false;
      final result = login(talk: true).signIn().whenComplete(() => done = true);
      await t.pump();
      t.leaveApp();
      t.comeBackToApp();
      await t.pump(const Duration(seconds: 5));
      // Android는 SDK가 스스로 답하므로 세지 않는다.
      expect(done, platform == TargetPlatform.iOS);
      talk.complete(_token('talk'));
      await t.pump();
      expect(await result, platform == TargetPlatform.iOS ? isNull : 'talk');
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
