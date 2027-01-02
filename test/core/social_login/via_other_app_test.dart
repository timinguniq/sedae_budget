import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/core/social_login/via_other_app.dart';

import '../../helper/app_lifecycle.dart';

void main() {
  late Completer<String?> sdk;
  late List<String?> answers;

  void signIn() {
    sdk = Completer();
    answers = [];
    unawaited(viaOtherApp(sdk.future).then(answers.add));
  }

  testWidgets('로그인하고 돌아오면 SDK의 답을 준다', (t) async {
    signIn();
    t.leaveApp();
    await t.pump(const Duration(minutes: 3)); // 다른 앱에 얼마나 있든 기다린다
    expect(answers, isEmpty);
    t.comeBackToApp();
    await t.pump(const Duration(seconds: 4));
    sdk.complete('token');
    await t.pump();
    expect(answers, ['token']);
  });

  testWidgets('돌아온 뒤 5초 동안 답이 없으면 그만둔 것이다', (t) async {
    signIn();
    t.leaveApp();
    t.comeBackToApp();
    await t.pump(const Duration(milliseconds: 4999));
    expect(answers, isEmpty);
    await t.pump(const Duration(milliseconds: 1));
    expect(answers, [null]);

    sdk.complete('늦은 답'); // 이미 그만둔 것으로 봤다
    await t.pump();
    expect(answers, [null]);
  });

  testWidgets('돌아왔다가 다시 가면 처음부터 센다', (t) async {
    signIn();
    t.leaveApp();
    t.comeBackToApp();
    await t.pump(const Duration(seconds: 3));
    t.leaveApp();
    await t.pump(const Duration(seconds: 30));
    expect(answers, isEmpty);
    t.comeBackToApp();
    await t.pump(const Duration(seconds: 3));
    expect(answers, isEmpty);
    await t.pump(const Duration(seconds: 2));
    expect(answers, [null]);
  });

  // iOS가 "다른 앱을 열까요?" 창을 띄우면 앱은 잠깐 비활성이 될 뿐 숨지 않는다.
  testWidgets('앱을 떠나지 않았으면 세지 않는다', (t) async {
    signIn();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(minutes: 1));
    expect(answers, isEmpty);
    sdk.complete(null);
    await t.pump();
    expect(answers, [null]);
  });

  testWidgets('SDK의 실패는 그대로 던진다', (t) async {
    final failed = expectLater(
      viaOtherApp(Future<String?>.error(StateError('고장'))),
      throwsStateError,
    );
    await t.pump();
    await failed;
  });
}
