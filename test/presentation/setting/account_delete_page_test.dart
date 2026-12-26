import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/login/login.view_model.dart';
import 'package:sedae_budget/presentation/presentation.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../../helper/fakes.dart';

const _profile = UserProfile(
  ageGroup: AgeGroup.thirties,
  monthlyIncome: 3000000,
);
const _customs = [
  CustomCategory(id: 'c1', name: '반려식물', base: BudgetCategory.etc),
  CustomCategory(id: 'c2', name: '구독', base: BudgetCategory.communication),
];

const _pageMark = '탈퇴하면 내 기록이\n모두 삭제돼요';
const _sheetMark = '정말 탈퇴하시겠어요?';
const _doneMark = '탈퇴가 완료됐어요';
const _loginMark = 'Google로 시작하기';

final _agree = find.byKey(const Key('account-delete-agree'));
final _openSheet = find.byKey(const Key('account-delete-button'));
final _confirm = find.byKey(const Key('account-delete-confirm'));
final _cancel = find.byKey(const Key('account-delete-cancel'));

/// 앱이 적을 수 있는 가장 이른 날과 오늘의 지출, 그리고 수입 하나.
List<Transaction> _records() => [
  for (final (date, type) in [
    (YearMonth.earliest.start, TransactionType.expense),
    (DateTime.now(), TransactionType.expense),
    (DateTime.now(), TransactionType.income),
  ])
    Transaction.create(
      amount: 1000,
      base: BudgetCategory.cafe,
      date: date,
      type: type,
    ),
];

Future<StubServer> _seed(
  WidgetTester t, {
  AuthProvider provider = AuthProvider.kakao,
}) => t.seedServer(
  provider: provider,
  profile: _profile,
  categories: _customs,
  transactions: _records(),
);

/// 앱의 라우터로 홈까지 켠 뒤 설정을 거쳐 회원 탈퇴 화면을 연다. 사용자가 여는 길 그대로다.
Future<ProviderContainer> _open(
  WidgetTester t,
  StubServer server, {
  Size size = const Size(390, 844),
  AppTheme? theme,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.reset);
  final ads = FakeAdService();
  final container = fakeContainer(
    server: server,
    adService: ads,
    themeModeStore: await fakeThemeModeStore(),
    launchInterstitial: await fakeLaunchInterstitial(ads),
  );
  await t.pumpWidget(
    fakeScope(
      container,
      // 앱(MyApp)처럼 watch한다. read만 하면 듣는 곳이 없어 라우터가 게이트의 변화를 받지 못한다.
      Consumer(
        builder: (_, ref, _) => MaterialApp.router(
          routerConfig: ref.watch(routerProvider),
          theme: materialTheme(theme ?? LightTheme()),
        ),
      ),
    ),
  );
  await t.pump();
  await t.pump(const Duration(milliseconds: 2100)); // 스플래시 2초
  await t.settle();
  rootNavigatorKey.currentContext!.push(RoutePath.setting.path);
  await t.settle();
  await t.scrollUntilVisible(find.text('회원 탈퇴'), 100);
  await t.tap(find.text('회원 탈퇴'));
  await t.settle();
  return container;
}

/// 동의하고 최종 확인 시트를 연다.
Future<void> _agreeAndOpenSheet(WidgetTester t) async {
  await t.tap(_agree);
  await t.pump();
  await t.tap(_openSheet);
  await t.settle();
  expect(find.text(_sheetMark), findsOneWidget);
}

bool _enabled(WidgetTester t, Finder button) =>
    t
        .widget<ButtonStyleButton>(
          find.descendant(
            of: button,
            matching: find.bySubtype<ButtonStyleButton>(),
            matchRoot: true,
          ),
        )
        .onPressed !=
    null;

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  testWidgets('지워지는 것을 로그인한 사용자의 실제 값으로 보여준다', (t) async {
    await _open(t, await _seed(t, provider: AuthProvider.naver));

    expect(find.text(_pageMark), findsOneWidget);
    expect(find.text('네이버 사용자 님 계정'), findsOneWidget);
    expect(find.byType(ProviderBadge), findsOneWidget);
    expect(find.text('네이버'), findsOneWidget);
    // 수입도, 가장 이른 달의 거래도 지워지므로 센다.
    expect(find.text('지출·수입 기록'), findsOneWidget);
    expect(find.text('3건'), findsOneWidget);
    expect(find.text('2개'), findsOneWidget);
    expect(find.text('나이대 · 월 소득'), findsOneWidget);
    expect(find.text('이미 합산된 또래 통계는 남아요'), findsOneWidget);
  });

  testWidgets('건수를 불러오지 못하면 숫자만 빼고, 탈퇴는 할 수 있다', (t) async {
    final server = await _seed(t);
    server.faults
      ..fail('GET', '/v1/transactions')
      ..fail('GET', '/v1/categories');
    await _open(t, server);

    expect(find.text('지출·수입 기록'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+(건|개)')), findsNothing);

    await _agreeAndOpenSheet(t);
    expect(find.textContaining('지출·수입 기록과 계정 정보가 바로 삭제돼요.'), findsOneWidget);
    await t.tap(_confirm);
    await t.settle();
    expect(find.text(_doneMark), findsOneWidget);
  });

  testWidgets('동의는 기본으로 꺼져 있고, 동의한 동안만 탈퇴하기를 누를 수 있다', (t) async {
    await _open(t, await _seed(t));
    final semantics = t.ensureSemantics();

    expect(t.getSemantics(_agree), isSemantics(isChecked: false));
    expect(_enabled(t, _openSheet), isFalse);

    await t.tap(find.text('안내를 모두 확인했고, 탈퇴에 동의해요.'));
    await t.pump();
    expect(
      t.getSemantics(_agree),
      isSemantics(isChecked: true, hasTapAction: true),
    );
    expect(_enabled(t, _openSheet), isTrue);

    await t.tap(_agree);
    await t.pump();
    expect(_enabled(t, _openSheet), isFalse);
    semantics.dispose();
  });

  testWidgets('최종 확인은 취소하거나 딤을 누르면 닫히고, 탈퇴를 보내지 않는다', (t) async {
    final server = await _seed(t);
    await _open(t, server);
    await _agreeAndOpenSheet(t);
    expect(
      find.text('지출·수입 기록 3건과 계정 정보가 바로 삭제돼요.\n삭제한 뒤에는 되돌릴 수 없어요.'),
      findsOneWidget,
    );

    await t.tap(_cancel);
    await t.settle();
    expect(find.text(_sheetMark), findsNothing);
    expect(find.text(_pageMark), findsOneWidget);

    await t.tap(_openSheet); // 동의는 그대로다
    await t.settle();
    await t.tapAt(const Offset(195, 60)); // 딤
    await t.settle();
    expect(find.text(_sheetMark), findsNothing);
    expect(find.text(_pageMark), findsOneWidget);
    expect(server.faults.count('DELETE', '/v1/me'), 0);
  });

  testWidgets('탈퇴하면 완료 화면이 뜨고, 뒤로 갈 수 없고, 처음으로를 누르면 로그인 화면이다', (t) async {
    final server = await _seed(t);
    await _open(t, server);
    await _agreeAndOpenSheet(t);

    await t.tap(_confirm);
    await t.settle();
    expect(find.text(_doneMark), findsOneWidget);
    expect(find.text(_sheetMark), findsNothing);
    expect(find.text(_pageMark), findsNothing);
    expect(server.tokens.token, isNull);

    // 처리하지 않은 뒤로 가기(false)는 앱을 닫는다.
    expect(await t.binding.handlePopRoute(), isTrue);
    await t.settle();
    expect(find.text(_doneMark), findsOneWidget);

    await t.tap(find.text('처음으로'));
    await t.settle();
    expect(find.text(_loginMark), findsOneWidget);
    expect(find.text(_doneMark), findsNothing);
    expect(find.text('로그인이 만료됐어요. 다시 로그인해 주세요'), findsNothing);

    // 다시 가입하면 프로필부터 새로 고르는 빈 계정이다.
    await t.tap(find.text('카카오로 시작하기'));
    await t.settle();
    expect(find.text('먼저 나이대를 알려주세요'), findsOneWidget);
  });

  testWidgets('탈퇴하지 못하면 시트 안에 이유를 보이고 로그인 상태로 둔다. 다시 누르면 된다', (t) async {
    final server = await _seed(t);
    server.faults.fail('DELETE', '/v1/me', times: 1);
    final container = await _open(t, server);
    await _agreeAndOpenSheet(t);

    await t.tap(_confirm);
    await t.settle();
    expect(find.text('탈퇴하지 못했어요. 인터넷에 연결되어 있지 않아요'), findsOneWidget);
    expect(find.text(_sheetMark), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(container.read(authProvider).value?.provider, AuthProvider.kakao);

    await t.tap(_confirm);
    await t.pump(Duration.zero);
    await t.pump(const Duration(milliseconds: 100));
    // 완료 화면으로 바뀌는 동안 시트가 아직 보인다. 지난 실패나 비워진 계정의 건수(0건)를 보이지 않는다.
    expect(find.text(_sheetMark), findsOneWidget);
    expect(find.textContaining('탈퇴하지 못했어요'), findsNothing);
    expect(find.textContaining('지출·수입 기록 3건과'), findsOneWidget);
    await t.settle();
    expect(find.text(_doneMark), findsOneWidget);
  });

  // 이미 보낸 탈퇴는 취소할 수 없다. 닫히면 취소된 것으로 보인다.
  testWidgets('응답을 기다리는 동안 다시 누르거나 닫을 수 없다', (t) async {
    final server = await _seed(t);
    final reply = server.faults.hold('DELETE', '/v1/me');
    await _open(t, server);
    await _agreeAndOpenSheet(t);

    await t.tap(_confirm);
    await t.pump();
    expect(_enabled(t, _confirm), isFalse);
    expect(_enabled(t, _cancel), isFalse);

    await t.tapAt(const Offset(195, 60)); // 딤
    await t.pumpAndSettle();
    expect(find.text(_sheetMark), findsOneWidget);
    await t.binding.handlePopRoute(); // 뒤로 가기
    await t.pumpAndSettle();
    expect(find.text(_sheetMark), findsOneWidget);
    await t.fling(find.text(_sheetMark), const Offset(0, 400), 2000); // 끌어내리기
    await t.pumpAndSettle();
    expect(find.text(_sheetMark), findsOneWidget);

    reply.complete();
    await t.settle();
    expect(find.text(_doneMark), findsOneWidget);
    expect(server.faults.count('DELETE', '/v1/me'), 1);
  });

  // 넘치면 테스트가 실패한다(RenderFlex overflow).
  for (final (name, theme) in [('라이트', LightTheme()), ('다크', DarkTheme())]) {
    testWidgets('작은 화면(360×640, $name)에서도 넘치지 않고 끝까지 할 수 있다', (t) async {
      await _open(t, await _seed(t), size: const Size(360, 640), theme: theme);
      await _agreeAndOpenSheet(t);
      await t.tap(_confirm);
      await t.settle();
      expect(find.text(_doneMark), findsOneWidget);
      await t.tap(find.text('처음으로'));
      await t.settle();
      expect(find.text(_loginMark), findsOneWidget);
    });
  }
}
