import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/app_tester.dart';

void main() {
  double shadow(WidgetTester t) => t
      .widget<Material>(
        find.descendant(
          of: find.byType(FilledButton),
          matching: find.byType(Material),
        ),
      )
      .elevation;

  // 이전에는 누를 수 없는 회색 버튼에도 코랄 그림자가 남았다.
  testWidgets('누를 수 없는 버튼은 그림자가 없다', (t) async {
    await t.pumpPart(const FilledButton(onPressed: null, child: Text('저장')));
    expect(shadow(t), 0);
  });

  testWidgets('누를 수 있는 버튼은 그림자가 있다', (t) async {
    await t.pumpPart(FilledButton(onPressed: () {}, child: const Text('저장')));
    expect(shadow(t), greaterThan(0));
  });
}
