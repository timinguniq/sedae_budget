import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/presentation/page/setting/widget/index.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../../helper/app_tester.dart';

void main() {
  const ink = Color(0xFF123456);

  Color? colorOf(WidgetTester t, String text) =>
      t.widget<Text>(find.text(text)).style?.color;

  testWidgets('섹션 라벨은 위 여백과 색을 화면이 정하고, 색이 없으면 assistive다', (t) async {
    await t.pumpPart(
      const Column(
        children: [
          SectionLabel('화면', top: 22),
          SectionLabel('삭제되는 정보', top: 24, color: ink),
        ],
      ),
    );

    expect(colorOf(t, '화면'), LightTheme().color.label.assistive);
    expect(colorOf(t, '삭제되는 정보'), ink);

    final first = t.getRect(find.byType(SectionLabel).first);
    final text = t.getRect(find.text('화면'));
    expect(text.top - first.top, 22);
    expect(first.bottom - text.bottom, 9);
    expect(text.left - first.left, 4);
  });
}
