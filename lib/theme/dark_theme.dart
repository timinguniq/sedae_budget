import 'package:flutter/material.dart';
import 'package:sedae_budget/theme/theme.dart';

class DarkTheme implements AppTheme {
  @override
  Brightness brightness = Brightness.dark;

  @override
  AppColor color = const AppColor(
    primary: PrimaryColorType(
      normal: Palette.primaryNormal,
      strong: Palette.primaryHeavy,
      tint: Palette.coralTintDark,
    ),
    label: LabelColorType(
      normal: Palette.darkText,
      strong: Palette.darkText,
      neutral: Palette.darkTextSecondary,
      alternative: Palette.darkTextMuted,
      assistive: Palette.darkTextFaint,
      disable: Palette.darkTextDisabled,
      white: Palette.labelWhite,
    ),
    background: BackgroundColorType(
      normal: Palette.darkBg,
      surface: Palette.darkSurface,
      alternative: Palette.darkSurfaceSunken,
    ),
    line: LineColorType(
      normal: Palette.darkBorder,
      strong: Palette.darkText,
      neutral: Palette.darkSurfaceSunken,
      alternative: Palette.darkBorder,
    ),
    status: StatusColorType(destructive: Palette.statusDestructive),
    static: StaticColorType(white: Palette.staticWhite),
    fill: FillColorType(
      white: Palette.darkSurface,
      grey: Palette.darkSurfaceSunken,
    ),
    material: MaterialColorType(scrim40: Palette.materialScrim40),
  );

  @override
  late AppTypo typo = AppTypo(fontColor: color.label.strong);

  @override
  AppDeco deco = const AppDeco(
    coralShadow: [
      BoxShadow(
        color: Color(0x42F2603C),
        blurRadius: 26,
        offset: Offset(0, 12),
      ),
    ],
  );
}
