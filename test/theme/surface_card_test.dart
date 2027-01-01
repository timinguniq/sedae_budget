import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../helper/app_tester.dart';

void main() {
  testWidgets('SurfaceCard and InkCard render children', (tester) async {
    await tester.pumpPart(
      const Column(
        children: [
          SurfaceCard(child: Text('surface')),
          InkCard(child: Text('ink')),
        ],
      ),
    );
    expect(find.text('surface'), findsOneWidget);
    expect(find.text('ink'), findsOneWidget);
  });

  testWidgets('DividedCard는 행 사이에만 구분선을 긋고, 구분선은 좌우를 비운다', (tester) async {
    const rows = [
      SizedBox(key: Key('a'), height: 40, width: double.infinity),
      SizedBox(key: Key('b'), height: 40, width: double.infinity),
      SizedBox(key: Key('c'), height: 40, width: double.infinity),
    ];
    await tester.pumpPart(
      const Column(children: [DividedCard(indent: 17, rows: rows)]),
    );

    final card = tester.getRect(find.byType(DividedCard));
    final a = tester.getRect(find.byKey(const Key('a')));
    final b = tester.getRect(find.byKey(const Key('b')));
    final c = tester.getRect(find.byKey(const Key('c')));
    expect(a.top, card.top + 1); // 카드 테두리
    expect(b.top, a.bottom + 1);
    expect(c.top, b.bottom + 1);
    expect(c.bottom, card.bottom - 1);

    final lines = find.descendant(
      of: find.byType(DividedCard),
      matching: find.byType(ColoredBox),
    );
    expect(lines, findsNWidgets(2));
    final line = tester.getRect(lines.first);
    expect(line.left, a.left + 17);
    expect(line.right, a.right - 17);
    expect(
      tester.widget<ColoredBox>(lines.first).color,
      LightTheme().color.line.alternative,
    );
  });

  testWidgets('SurfaceCard onTap fires', (tester) async {
    var taps = 0;
    await tester.pumpPart(
      SurfaceCard(onTap: () => taps++, child: const Text('tap')),
    );
    await tester.tap(find.text('tap'));
    expect(taps, 1);
  });
}
