import 'package:flutter/widgets.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 설정 계열 화면의 섹션 라벨. 위 여백과 색은 화면마다 다르고 나머지는 같다.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, required this.top, this.color});

  final String text;
  final double top;

  /// 없으면 assistive.
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, top, 4, 9),
    child: Text(
      text,
      style: context.typo.sectionLabel.copyWith(
        color: color ?? context.color.label.assistive,
      ),
    ),
  );
}
