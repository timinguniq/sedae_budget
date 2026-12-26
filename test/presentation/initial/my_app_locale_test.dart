import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sedae_budget/main.dart';
import 'package:sedae_budget/presentation/presentation.dart';

import '../../helper/fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  // 이전에는 Material 문구에 한국어가 없어 날짜 선택 창이 'Select date·Cancel·OK'로 떴다.
  testWidgets('기기 언어가 영어여도 날짜 선택 창은 한국어다', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.reset);
    t.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);

    final server = await t.seedServer(profile: noIncomeProfile);
    final container = fakeContainer(
      server: server,
      launchInterstitial: await fakeLaunchInterstitial(FakeAdService()),
      themeModeStore: await fakeThemeModeStore(),
    );
    await t.pumpWidget(fakeScope(container, const MyApp()));
    await t.pump(const Duration(milliseconds: 2100)); // 스플래시 타이머를 끝낸다
    await t.settle();
    container.read(routerProvider).push(RoutePath.transactionEdit.path);
    await t.settle();

    final now = DateTime.now();
    await t.tap(find.text('${now.year}.${now.month}.${now.day}'));
    await t.settle();

    for (final text in ['날짜 선택', '취소', '확인', '${now.year}년 ${now.month}월']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
  });
}
