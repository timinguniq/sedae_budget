import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/onboarding/onboarding_flow.page.dart';
import 'package:sedae_budget/presentation/widget/common/age_group_picker.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../../helper/fakes.dart';

void main() {
  /// 온보딩을 띄우고 소득 단계까지 진행한다.
  Future<void> pumpToIncomeStep(
    WidgetTester t,
    ProviderContainer container,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (_, _) => const OnboardingFlowPage(),
        ),
        GoRoute(
          path: '/budget',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
      ],
    );
    await t.pumpWidget(
      fakeScope(
        container,
        MaterialApp.router(
          routerConfig: router,
          theme: materialTheme(LightTheme()),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.text('20대'));
    await t.pump();
    await t.tap(find.text('다음'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.pump();
  }

  // 이전에는 저장 실패를 버리고 홈으로 보냈고, 가드가 말없이 온보딩으로 되돌렸다.
  testWidgets('프로필 저장이 실패하면 홈으로 가지 않고 이유를 보여준다', (t) async {
    final server = await t.seedServer();
    server.faults.fail('PUT', '/v1/me/profile');
    await pumpToIncomeStep(t, fakeContainer(server: server));

    await t.tap(find.text('시작하기'));
    await t.settle(); // 저장 실패 → SnackBar 등장

    expect(find.text('HOME'), findsNothing);
    expect(find.text('저장하지 못했어요. 인터넷에 연결되어 있지 않아요'), findsOneWidget);
  });

  // 이전에는 저장 응답을 기다리는 동안 다시 누르면 프로필을 두 번 보냈다.
  testWidgets('저장 응답을 기다리는 동안 다시 눌러도 한 번만 보낸다', (t) async {
    final server = await t.seedServer();
    final reply = server.faults.hold('PUT', '/v1/me/profile');
    await pumpToIncomeStep(t, fakeContainer(server: server));
    final start = find.widgetWithText(FilledButton, '시작하기');

    await t.tap(start);
    await t.pump();
    expect(t.widget<FilledButton>(start).onPressed, isNull);
    await t.tap(start, warnIfMissed: false);
    await t.pump();

    reply.complete();
    await t.settle();
    expect(server.faults.count('PUT', '/v1/me/profile'), 1);
  });

  // 꺼진 버튼을 그리기 전(같은 프레임)에 다시 눌리면 버튼은 아직 켜져 있다.
  testWidgets('다시 그리기 전에 두 번 눌려도 한 번만 보낸다', (t) async {
    final server = await t.seedServer();
    final reply = server.faults.hold('PUT', '/v1/me/profile');
    await pumpToIncomeStep(t, fakeContainer(server: server));
    final start = find.widgetWithText(FilledButton, '시작하기');

    await t.tap(start);
    await t.tap(start);
    await t.pump();

    reply.complete();
    await t.settle();
    expect(server.faults.count('PUT', '/v1/me/profile'), 1);
  });

  /// 나이대 단계이고 고른 나이대(20대)가 그대로 남아 있다.
  void expectAgeStepWithChoice(WidgetTester t) {
    expect(find.text('먼저 나이대를 알려주세요'), findsOneWidget);
    expect(find.text('월 소득은\n어느 정도인가요?'), findsNothing);
    expect(
      t.widget<AgeGroupPicker>(find.byType(AgeGroupPicker)).selected,
      AgeGroup.twenties,
    );
  }

  // 이전에는 소득 단계에서 나이대를 다시 고를 방법이 없었다.
  testWidgets('소득 단계의 ‹를 누르면 고른 나이대를 둔 채 나이대 단계로 돌아간다', (t) async {
    await pumpToIncomeStep(t, fakeContainer());

    await t.tap(find.byIcon(Icons.chevron_left));
    await t.pumpAndSettle();

    expectAgeStepWithChoice(t);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });

  // 이전에는 Android 뒤로 가기가 소득 단계에서도 앱을 나갔다.
  testWidgets('시스템 뒤로 가기는 소득 단계에서 나이대 단계로, 나이대 단계에서는 앱 밖으로 간다', (t) async {
    await pumpToIncomeStep(t, fakeContainer());

    expect(await t.binding.handlePopRoute(), isTrue);
    await t.pumpAndSettle();
    expectAgeStepWithChoice(t);

    expect(await t.binding.handlePopRoute(), isFalse);
  });

  // 이미 보낸 나이대를 다시 고를 수 있는 것처럼 보이지 않게 한다.
  testWidgets('저장 응답을 기다리는 동안은 나이대 단계로 돌아가지 않는다', (t) async {
    final server = await t.seedServer();
    final reply = server.faults.hold('PUT', '/v1/me/profile');
    await pumpToIncomeStep(t, fakeContainer(server: server));
    await t.tap(find.text('시작하기'));
    await t.pump();

    await t.tap(find.byIcon(Icons.chevron_left));
    expect(await t.binding.handlePopRoute(), isTrue);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('시작하기'), findsOneWidget);

    reply.complete();
    await t.settle();
  });

  testWidgets('age select enables 다음, income step shows 시작하기', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);

    final router = GoRouter(
      initialLocation: '/onboarding',
      routes: [
        GoRoute(
          path: '/onboarding',
          builder: (_, _) => const OnboardingFlowPage(),
        ),
        GoRoute(
          path: '/budget',
          builder: (_, _) => const Scaffold(body: Text('HOME')),
        ),
      ],
    );
    await t.pumpWidget(
      fakeScope(
        fakeContainer(),
        MaterialApp.router(
          routerConfig: router,
          theme: materialTheme(LightTheme()),
        ),
      ),
    );
    await t.pump();

    expect(find.text('다음'), findsOneWidget);
    await t.tap(find.text('20대'));
    await t.pump();
    await t.tap(find.text('다음'));
    await t.pump(); // process tap → starts nextPage() animation
    await t.pump(
      const Duration(milliseconds: 300),
    ); // advance through 250ms animation
    await t.pump(); // rebuild after onPageChanged setState
    expect(find.text('시작하기'), findsOneWidget);
    // 소득은 서버에 저장된다. 이전 문구는 '기기에 안전하게 보관'이라고 했다.
    expect(
      find.text('소득 정보는 저축률 계산과 또래 비교에만 쓰이고, 비교는 익명 통계로만 이뤄져요.'),
      findsOneWidget,
    );
    expect(find.textContaining('기기에'), findsNothing);
    // 소득은 저축률·잔액의 기준이기도 하다. 이전 문구는 '또래 평균과 비교할 때만 사용해요.'였다.
    expect(find.text('저축률 계산과 또래 비교에만 사용해요.'), findsOneWidget);
  });
}
