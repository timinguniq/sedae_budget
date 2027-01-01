import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/presentation/presentation.dart';

import '../../helper/app_tester.dart';

void main() {
  testWidgets('BudgetBottomNav renders', (tester) async {
    await tester.pumpPart(
      BudgetBottomNav(currentIndex: 0, onTap: (_) {}, onFabTap: () {}),
    );
    expect(find.byType(BudgetBottomNav), findsOneWidget);
  });
}
