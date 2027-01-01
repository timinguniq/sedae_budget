import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/presentation/widget/index.dart';

import '../../helper/app_tester.dart';

void main() {
  Widget dialog(Axis direction) => CDialog<bool>(
    title: '지울까요?',
    description: '되돌릴 수 없어요.',
    direction: direction,
    buttons: [
      CDialogButton(
        label: '취소',
        result: false,
        color: const Color(0xFFE6E1D8),
        labelColor: const Color(0xFF6F6862),
      ),
      CDialogButton(label: '삭제하기', result: true),
    ],
  );

  Material buttonOf(WidgetTester t, String label) => t.widget<Material>(
    find.ancestor(of: find.text(label), matching: find.byType(Material)).first,
  );

  for (final direction in Axis.values) {
    testWidgets('버튼은 앱 기본 버튼 모양이다($direction)', (t) async {
      await t.pumpPart(dialog(direction));

      for (final label in ['취소', '삭제하기']) {
        final button = find.ancestor(
          of: find.text(label),
          matching: find.byType(FilledButton),
        );
        expect(t.getSize(button).height, 54, reason: label);
        expect(
          buttonOf(t, label).shape,
          isA<RoundedRectangleBorder>().having(
            (s) => s.borderRadius,
            'borderRadius',
            BorderRadius.circular(16),
          ),
          reason: label,
        );
      }
      // 글자 수가 달라도 두 버튼의 폭은 같다.
      final widths = t
          .widgetList<FilledButton>(find.byType(FilledButton))
          .map((b) => t.getSize(find.byWidget(b)).width)
          .toSet();
      expect(widths, hasLength(1));
    });
  }

  testWidgets('색을 준 버튼은 그 색으로 그리고 코랄 그림자가 없다', (t) async {
    await t.pumpPart(dialog(Axis.horizontal));
    expect(buttonOf(t, '취소').color, const Color(0xFFE6E1D8));
    expect(buttonOf(t, '취소').elevation, 0);
    expect(buttonOf(t, '삭제하기').color, const Color(0xFFF2603C));
    expect(buttonOf(t, '삭제하기').elevation, greaterThan(0));
  });
}
