import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/presentation/widget/layout/sheet_frame.dart';

import '../../helper/app_tester.dart';

void main() {
  const keyboardTop = 340.0;

  // 작은 폰에서 키보드가 올라오면 시트가 남은 자리보다 길다.
  testWidgets('키보드가 올라오면 그 위까지만 차지하고, 넘치는 내용은 스크롤해서 누른다', (t) async {
    var saved = false;
    await t.pumpPart(
      size: const Size(360, 640),
      Builder(
        builder: (context) => GestureDetector(
          onTap: () => SheetFrame.show<void>(
            context,
            SheetFrame(
              title: '제목',
              children: [
                const SizedBox(height: 420),
                GestureDetector(
                  onTap: () => saved = true,
                  child: const Text('저장'),
                ),
              ],
            ),
          ),
          child: const Text('열기'),
        ),
      ),
    );
    await t.tap(find.text('열기'));
    await t.pumpAndSettle();
    final fullHeight = t.getSize(find.byType(SheetFrame)).height;
    expect(fullHeight, greaterThan(640 * 9 / 16)); // 화면의 9/16에서 잘리지 않는다

    t.view.viewInsets = const FakeViewPadding(bottom: 640 - keyboardTop);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('저장'));
    await t.pumpAndSettle();

    expect(t.getBottomLeft(find.text('저장')).dy, lessThan(keyboardTop));
    await t.tap(find.text('저장'));
    expect(saved, isTrue);
  });

  // 글자 위만 막으면, 여백에서 시작한 끌기가 시트를 닫는다.
  for (final (locked, name) in [(true, '잠그면 안 닫힌다'), (false, '닫힌다')]) {
    testWidgets('시트 어디를 잡고 끌어내려도 $name', (t) async {
      await t.pumpPart(
        Builder(
          builder: (context) => GestureDetector(
            onTap: () => SheetFrame.show<void>(
              context,
              SheetFrame(
                title: '제목',
                locked: locked,
                children: const [SizedBox(height: 200)],
              ),
            ),
            child: const Text('열기'),
          ),
        ),
      );
      for (final grab in <Offset Function(Rect)>[
        (sheet) => sheet.topCenter + const Offset(0, 5),
        (sheet) => sheet.centerLeft + const Offset(8, 0),
        (sheet) => sheet.centerRight - const Offset(8, 0),
        (sheet) => sheet.bottomCenter - const Offset(0, 8),
        (sheet) => sheet.center,
        (_) => t.getCenter(find.text('제목')),
      ]) {
        if (find.byType(SheetFrame).evaluate().isEmpty) {
          await t.tap(find.text('열기'));
          await t.pumpAndSettle();
        }
        final start = grab(t.getRect(find.byType(SheetFrame)));
        await t.flingFrom(start, const Offset(0, 300), 2000);
        await t.pumpAndSettle();
        expect(
          find.byType(SheetFrame),
          locked ? findsOneWidget : findsNothing,
          reason: '$start',
        );
      }
    });
  }
}
