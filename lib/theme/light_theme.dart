import 'package:flutter/material.dart';
import 'package:sedae_budget/theme/theme.dart';

class LightTheme implements AppTheme {
  @override
  Brightness brightness = Brightness.light;

  @override
  AppColor color = const AppColor(
    primary: PrimaryColorType(
      normal: Palette.primaryNormal,
      strong: Palette.primaryStrong,
      tint: Palette.coralTint,
    ),
    label: LabelColorType(
      normal: Palette.labelNormal,
      strong: Palette.labelStrong,
      neutral: Palette.labelNeutral,
      alternative: Palette.labelAlternative,
      assistive: Palette.labelAssistive,
      disable: Palette.labelDisable,
      white: Palette.fillWhite,
    ),
    background: BackgroundColorType(
      normal: Palette.backgroundNormal,
      surface: Palette.surface,
      alternative: Palette.backgroundAlternative,
    ),
    line: LineColorType(
      normal: Palette.lineNormal,
      strong: Palette.lineStrong,
      neutral: Palette.lineNeutral,
      alternative: Palette.lineAlternative,
    ),
    status: StatusColorType(destructive: Palette.statusDestructive),
    static: StaticColorType(white: Palette.staticWhite),
    fill: FillColorType(white: Palette.fillWhite, grey: Palette.fillGrey),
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
