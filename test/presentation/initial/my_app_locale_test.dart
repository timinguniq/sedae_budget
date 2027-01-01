import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sedae_budget/presentation/presentation.dart';

import '../../helper/fakes.dart';

void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  // 이전에는 Material 문구에 한국어가 없어 날짜 선택 창이 'Select date·Cancel·OK'로 떴다.
  testWidgets('기기 언어가 영어여도 날짜 선택 창은 한국어다', (t) async {
    t.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);

    final server = await t.seedServer(profile: noIncomeProfile);
    final container = await fakeAppContainer(server: server);
    await t.bootApp(container);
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
