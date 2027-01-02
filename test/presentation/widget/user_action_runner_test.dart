import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/widget/common/failure_message.dart';
import 'package:sedae_budget/presentation/widget/common/user_action_runner.dart';

import '../../helper/app_tester.dart';

const _offline = ErrorResult(reason: FailureReason.offline, message: '');

/// 화면이 보내는 요청. 불린 횟수를 세고, [reply]가 끝날 때까지 기다린다.
class _Request {
  final reply = Completer<Result<int>>();
  int calls = 0;

  Future<Result<int>> send() {
    calls++;
    return reply.future;
  }
}

/// 누르면 [request]를 저장 동작으로 실행하는 버튼 하나짜리 화면. 버튼은 끄지 않는다(다시 누른 것은 모듈이 막는다).
class _Host extends StatefulWidget {
  const _Host(this.request, {this.onSuccess, this.onFailure});

  final _Request request;
  final void Function(int data)? onSuccess;
  final void Function(String message)? onFailure;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with UserActionRunner {
  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => runAction(
      UserAction.save,
      widget.request.send,
      onSuccess: widget.onSuccess,
      onFailure: widget.onFailure,
    ),
    child: Text(busy ? '보내는 중' : '보내기'),
  );
}

Future<void> _pump(WidgetTester t, _Host host) =>
    t.pumpPart(Center(child: host));

final _button = find.byType(TextButton);

void main() {
  testWidgets('응답을 기다리는 동안 다시 눌러도 한 번만 보낸다', (t) async {
    final request = _Request();
    await _pump(t, _Host(request));

    await t.tap(_button);
    await t.pump();
    expect(find.text('보내는 중'), findsOneWidget);
    await t.tap(_button);
    await t.pump();

    request.reply.complete(const Result.success(1));
    await t.pump();
    expect(request.calls, 1);
    expect(find.text('보내기'), findsOneWidget);
  });

  // 다시 그리기 전(같은 프레임)에 두 번 눌리면 화면은 아직 기다리는 중으로 보이지 않는다.
  testWidgets('다시 그리기 전에 두 번 눌려도 한 번만 보낸다', (t) async {
    final request = _Request();
    await _pump(t, _Host(request));

    await t.tap(_button);
    await t.tap(_button);
    await t.pump();

    request.reply.complete(const Result.success(1));
    await t.pump();
    expect(request.calls, 1);
  });

  testWidgets('응답이 오면 다시 보낼 수 있다', (t) async {
    final first = _Request();
    await _pump(t, _Host(first));
    await t.tap(_button);
    await t.pump();
    first.reply.complete(const Result.failure(_offline));
    await t.pump();

    final second = _Request();
    await _pump(t, _Host(second));
    await t.tap(_button);
    await t.pump();
    expect(second.calls, 1);
  });

  testWidgets('성공하면 화면의 다음 단계를 받은 값으로 한 번 부르고 문구는 없다', (t) async {
    final request = _Request();
    final done = <int>[];
    await _pump(t, _Host(request, onSuccess: done.add));

    await t.tap(_button);
    await t.pump();
    expect(done, isEmpty);
    request.reply.complete(const Result.success(7));
    await t.pumpAndSettle();

    expect(done, [7]);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('실패하면 하던 일과 이유를 스낵바로 보여주고 다음 단계는 부르지 않는다', (t) async {
    final request = _Request();
    final done = <int>[];
    await _pump(t, _Host(request, onSuccess: done.add));

    await t.tap(_button);
    await t.pump();
    request.reply.complete(const Result.failure(_offline));
    await t.pumpAndSettle();

    expect(find.text('저장하지 못했어요. 인터넷에 연결되어 있지 않아요'), findsOneWidget);
    expect(done, isEmpty);
    expect(find.text('보내기'), findsOneWidget);
  });

  // 카테고리 시트는 실패 문구를 시트 안에 보인다.
  testWidgets('실패 문구를 화면이 받으면 스낵바는 띄우지 않는다', (t) async {
    final request = _Request();
    final messages = <String>[];
    await _pump(t, _Host(request, onFailure: messages.add));

    await t.tap(_button);
    await t.pump();
    request.reply.complete(const Result.failure(_offline));
    await t.pumpAndSettle();

    expect(messages, ['저장하지 못했어요. 인터넷에 연결되어 있지 않아요']);
    expect(find.byType(SnackBar), findsNothing);
  });

  // 닫힌 화면에서 setState·문구·다음 단계를 부르면 오류다(setState() called after dispose).
  testWidgets('응답 전에 화면이 닫히면 아무것도 하지 않는다', (t) async {
    final success = _Request(), failure = _Request();
    final done = <int>[];
    await _pump(t, _Host(success, onSuccess: done.add));
    await t.tap(_button);
    await t.pump();
    await t.pumpPage(const Scaffold());

    success.reply.complete(const Result.success(1));
    await t.pump();
    expect(done, isEmpty);

    await _pump(t, _Host(failure));
    await t.tap(_button);
    await t.pump();
    await t.pumpPage(const Scaffold());

    failure.reply.complete(const Result.failure(_offline));
    await t.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(t.takeException(), isNull);
  });

  /// [host]를 다른 화면(BASE) 위에 push로 연 화면으로 띄운다.
  Future<NavigatorState> pumpPushed(WidgetTester t, _Host host) async {
    await t.pumpPart(const Text('BASE'));
    final navigator = t.state<NavigatorState>(find.byType(Navigator));
    navigator.push(
      MaterialPageRoute<void>(builder: (_) => Scaffold(body: host)),
    );
    await t.pumpAndSettle();
    return navigator;
  }

  // 닫히는 애니메이션 동안은 화면이 아직 남아 있다(mounted). 이전에는 이때 온 응답이 다음 단계(화면 닫기)를 불러
  // 아래 화면까지 닫았다.
  testWidgets('화면이 닫히는 중에 성공이 오면 다음 단계를 부르지 않는다', (t) async {
    final request = _Request();
    final done = <int>[];
    final navigator = await pumpPushed(t, _Host(request, onSuccess: done.add));
    await t.tap(_button);
    await t.pump();

    navigator.pop();
    await t.pump();
    await t.pump(const Duration(milliseconds: 50));
    expect(_button, findsOneWidget); // 아직 닫히는 중이다
    request.reply.complete(const Result.success(1));
    await t.pumpAndSettle();

    expect(done, isEmpty);
    expect(find.text('BASE'), findsOneWidget);
  });

  // 이전에는 다음 단계(화면 닫기)가 맨 위의 창을 닫았다. 점검 안내창이면 읽기도 전에 앱이 끝났다.
  testWidgets('위에 다른 창이 떠 있을 때 성공이 오면 다음 단계를 부르지 않고, 창이 닫힌 뒤 다시 보낼 수 있다', (
    t,
  ) async {
    final first = _Request();
    final done = <int>[];
    await _pump(t, _Host(first, onSuccess: done.add));
    await t.tap(_button);
    await t.pump();
    showDialog<void>(
      context: t.element(_button),
      builder: (_) => const Text('안내'),
    ).ignore();
    await t.pumpAndSettle();

    first.reply.complete(const Result.success(1));
    await t.pumpAndSettle();
    expect(done, isEmpty);
    expect(find.text('안내'), findsOneWidget);

    t.state<NavigatorState>(find.byType(Navigator)).pop();
    await t.pumpAndSettle();
    await t.tap(_button);
    await t.pumpAndSettle();
    expect(first.calls, 2);
    expect(done, [1]);
  });

  testWidgets('사용자가 그만둔 것은 실패로 알리지 않고, 다시 보낼 수 있다', (t) async {
    final request = _Request();
    final failures = <String>[];
    await _pump(t, _Host(request, onFailure: failures.add));
    await t.tap(_button);
    await t.pump();
    request.reply.complete(
      const Result.failure(
        ErrorResult(reason: FailureReason.canceled, message: ''),
      ),
    );
    await t.pump();
    expect(find.byType(SnackBar), findsNothing);
    expect(failures, isEmpty);
    expect(find.text('보내기'), findsOneWidget);
  });
}
