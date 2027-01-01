import 'package:flutter/material.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/widget/common/peer_text.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 시안 A 대형 등수 블록: "또래 N명 중 내 지출은" / `N등`(800·46 코랄) / 잉크 배지 `많이 쓰는 쪽 N%`.
class RankHeadline extends StatelessWidget {
  const RankHeadline({super.key, required this.rank});

  /// 또래 중 내 지출 순위. 표본이 없으면 헤드라인을 그리지 않는다(부르는 쪽이 판단).
  final PeerRank rank;

  @override
  Widget build(BuildContext context) {
    final r = rank;
    final coral = context.color.primary.normal;
    final (:number, :unit) = r.headlinePlace;
    return Column(
      children: [
        Text(
          r.headlineLead,
          style: context.typo.w600(
            12.5,
            color: context.color.label.alternative,
          ),
        ),
        const SizedBox(height: 1),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              number,
              style: context.typo.w800(46, letterSpacing: -2, color: coral),
            ),
            const SizedBox(width: 5),
            Text(unit, style: context.typo.w800(20, color: coral)),
          ],
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
          decoration: BoxDecoration(
            color: InkCard.colorOf(context),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            r.sideText,
            style: context.typo.w700(11.5, color: context.color.static.white),
          ),
        ),
      ],
    );
  }
}
