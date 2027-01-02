import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/core/social_login/index.dart';

import '../../helper/app_lifecycle.dart';

const _channel = MethodChannel('sedae_budget/naver_login');
const _login = NaverLogin(clientId: 'id', clientSecret: 'secret');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void native(Object? Function() answer) =>
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls.add(call);
        return answer();
      });

  setUp(calls.clear);
  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  test('우리 앱의 키로 로그인해 refresh token을 받는다', () async {
    native(() => 'refresh');
    expect(await _login.signIn(), 'refresh');
    expect(calls.single.method, 'signIn');
    expect(calls.single.arguments, {
      'clientId': 'id',
      'clientSecret': 'secret',
      'appName': '세대 가계부',
    });
  });

  test('그만두면 null, 실패하면 던진다', () async {
    native(() => null);
    expect(await _login.signIn(), isNull);
    native(() => throw PlatformException(code: 'server_error'));
    await expectLater(_login.signIn(), throwsA(isA<PlatformException>()));
  });

  test('키가 없으면 SDK를 부르지 않고 무엇이 없는지 말한다', () async {
    native(() => 'refresh');
    for (final (login, name) in const [
      (NaverLogin(clientId: '', clientSecret: 'secret'), 'NAVER_CLIENT_ID'),
      (NaverLogin(clientId: 'id', clientSecret: ''), 'NAVER_CLIENT_SECRET'),
    ]) {
      await expectLater(
        login.signIn(),
        throwsA(
          isA<StateError>().having((e) => e.message, 'message', contains(name)),
        ),
      );
    }
    expect(calls, isEmpty);
  });

  // 네이버 앱이 있으면 그 앱으로 넘어간다. 그냥 돌아오면 SDK가 답하지 않는다.
  for (final (installed, answered) in [(true, true), (false, false)]) {
    testWidgets('iOS: 네이버 앱 ${installed ? '있음' : '없음'} → 그냥 돌아오면 '
        '${answered ? '그만둔 것' : '웹 로그인 창이 그대로라 기다린다'}', (t) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      // 답하지 않는 SDK.
      messenger.setMockMethodCallHandler(
        _channel,
        (_) => Future.delayed(const Duration(minutes: 1), () => 'late'),
      );
      final asked = <String>[];
      final login = NaverLogin(
        clientId: 'id',
        clientSecret: 'secret',
        canOpen: (url) async {
          asked.add('$url');
          return installed;
        },
      );
      var done = false;
      final result = login.signIn().whenComplete(() => done = true);
      await t.pump();
      t.leaveApp();
      t.comeBackToApp();
      await t.pump(const Duration(seconds: 5));
      expect(asked, ['naversearchthirdlogin://']);
      expect(done, answered);
      await t.pump(const Duration(minutes: 1));
      expect(await result, answered ? isNull : 'late');
      debugDefaultTargetPlatformOverride = null;
    });
  }
}
