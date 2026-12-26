import 'package:flutter/material.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 회원 탈퇴 흐름의 잉크색 버튼(탈퇴하기·처음으로). 전체 폭이고, 크기·모서리·글꼴은 앱의 [FilledButton] 테마 그대로다.
/// 다크에서는 배경과 글씨의 명암을 뒤집는다.
class InkButton extends StatelessWidget {
  const InkButton({super.key, required this.label, required this.onPressed});

  final String label;

  /// null이면 비활성.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: context.color.label.normal,
        foregroundColor: context.color.background.surface,
        disabledBackgroundColor: context.color.background.alternative,
        disabledForegroundColor: context.color.label.alternative,
        shadowColor: Palette.labelNormal.withValues(alpha: 0.2),
        elevation: onPressed == null ? 0 : 6,
      ),
      onPressed: onPressed,
      child: Text(label),
    ),
  );
}
