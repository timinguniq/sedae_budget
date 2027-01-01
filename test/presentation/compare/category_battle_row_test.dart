import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/compare/widget/category_battle_row.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../../helper/app_tester.dart';

Widget _row(int mine, int peer) => SizedBox(
  width: 350,
  child: CategoryBattleRow(
    category: BudgetCategory.groceries,
    comparison: PeerComparison.of(mine: mine, peer: peer)!,
  ),
);

void main() {
  testWidgets('more than peer → +N% (coral side)', (tester) async {
    await tester.pumpPart(_row(150, 100));
    expect(find.text('+50%'), findsOneWidget);
    expect(find.text(BudgetCategory.groceries.label), findsOneWidget);
  });

  testWidgets('less than peer → −N%', (tester) async {
    await tester.pumpPart(_row(90, 100));
    expect(find.text('−10%'), findsOneWidget);
  });

  // 덜 쓴 막대는 글자색(label.alternative)보다 흐린 label.disable이다.
  testWidgets('덜 쓴 막대는 흐린 회색이다', (tester) async {
    await tester.pumpPart(_row(90, 100));
    final bar = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(CategoryBattleRow),
        matching: find.byType(DecoratedBox),
      ),
    );
    expect((bar.decoration as BoxDecoration).color, Palette.labelDisable);
  });

  testWidgets('반올림해 0%면 비슷', (tester) async {
    await tester.pumpPart(_row(1004, 1000));
    expect(find.text('비슷'), findsOneWidget);
  });
}
