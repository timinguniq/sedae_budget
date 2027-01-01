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
}
