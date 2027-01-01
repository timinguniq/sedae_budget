import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/compare/widget/distribution_histogram.dart';

import '../../helper/app_tester.dart';

/// 표본이 0원부터 1,500원까지라 한 칸이 100원이다.
PeerStats _stats(int average) => PeerStats(
  ageGroup: AgeGroup.thirties,
  avgMonthlyExpense: average,
  avgSavingsRate: 0.2,
  avgByCategory: const {},
  samples: const [0, 200, 300, 350, 400, 700, 1500],
);

void main() {
  const width = 390.0;
  const slot = width / DistributionHistogram.buckets;

  Future<(Rect low, Rect average, Rect high)> labels(
    WidgetTester t,
    int average,
  ) async {
    await t.pumpPart(
      DistributionHistogram(stats: _stats(average), myExpense: 700),
    );
    return (
      t.getRect(find.text('적게 씀')),
      t.getRect(find.text('평균')),
      t.getRect(find.text('많이 씀')),
    );
  }

  // 이전에는 평균이 어디든 늘 가운데에 적었다. 분포가 한쪽으로 치우치면 평균이 아닌 막대를 가리켰다.
  for (final (average, bar) in [(350, 3), (750, 7), (1050, 10)]) {
    testWidgets('평균 $average원이면 \'평균\'은 ${bar + 1}번째 막대 아래다', (t) async {
      final (low, avg, high) = await labels(t, average);
      expect(avg.center.dx, moreOrLessEquals(slot * (bar + 0.5), epsilon: 0.5));
      expect(low.left, 0);
      expect(high.right, width);
      expect(avg.top, low.top);
    });
  }

  // 화면이 그대로 있는 채 또래 통계만 바뀐다(나이대를 고쳤을 때).
  testWidgets('평균이 바뀌면 \'평균\'도 옮겨 간다', (t) async {
    final average = ValueNotifier(350);
    addTearDown(average.dispose);
    await t.pumpPart(
      ValueListenableBuilder(
        valueListenable: average,
        builder: (_, value, _) =>
            DistributionHistogram(stats: _stats(value), myExpense: 700),
      ),
    );
    final before = t.getCenter(find.text('평균')).dx;
    average.value = 1050;
    await t.pump();
    expect(
      t.getCenter(find.text('평균')).dx - before,
      moreOrLessEquals(slot * 7, epsilon: 0.5),
    );
  });

  testWidgets('평균이 끝 막대면 \'평균\'은 끝 글자와 겹치지 않게 비켜선다', (t) async {
    final (low, atLow, _) = await labels(t, 0);
    expect(atLow.left, greaterThan(low.right));
    expect(atLow.center.dx, lessThan(slot * 4));

    final (_, atHigh, high) = await labels(t, 1500);
    expect(atHigh.right, lessThan(high.left));
    expect(atHigh.center.dx, greaterThan(slot * 11));
  });
}
