import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/presentation.dart';

import '../../helper/fakes.dart';

/// 1월 31일 밤에 앱을 켠 뒤 2월 1일이 된다.
void main() {
  setUpAll(() => initializeDateFormatting('ko'));

  late DateTime now;
  setUp(() => now = DateTime(2027, 1, 31, 23));

  Future<ProviderContainer> boot(WidgetTester t) async {
    final container = await fakeAppContainer(
      server: await t.seedServer(profile: noIncomeProfile),
      clock: () => now,
    );
    await t.bootApp(container);
    expect(find.text('2027년 1월'), findsOneWidget);
    return container;
  }

  // 이전에는 앱을 다시 열어도 1월을 '이번 달'이라고 보였다.
  testWidgets('앱으로 돌아오면 새 이번 달을 보인다', (t) async {
    await boot(t);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    now = DateTime(2027, 2, 1, 9);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.settle();

    expect(find.text('2027년 2월'), findsOneWidget);
    expect(find.text('이번 달 요약'), findsOneWidget);
  });

  // 화면을 켜 둔 채 자정을 넘기면 돌아오는 일이 없다. 이전에는 새 거래가 1월 1일로 적혔다.
  testWidgets('앱을 보고 있는 동안 달이 바뀌어도 새 거래는 오늘로 적는다', (t) async {
    final container = await boot(t);

    now = DateTime(2027, 2, 1, 0, 5);
    t.widget<BudgetBottomNav>(find.byType(BudgetBottomNav)).onFabTap();
    await t.settle();

    expect(container.read(selectedMonthProvider), YearMonth.of(now));
    expect(find.text('2027.2.1'), findsOneWidget);
  });
}
