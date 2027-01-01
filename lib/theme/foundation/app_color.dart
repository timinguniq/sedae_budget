part of 'app_theme.dart';

class AppColor {
  const AppColor({
    required this.primary,
    required this.label,
    required this.background,
    required this.line,
    required this.status,
    required this.static,
    required this.fill,
    required this.material,
  });

  final PrimaryColorType primary;
  final LabelColorType label;
  final BackgroundColorType background;
  final LineColorType line;
  final StatusColorType status;
  final StaticColorType static;
  final FillColorType fill;
  final MaterialColorType material;
}

class PrimaryColorType {
  const PrimaryColorType({
    required this.normal,
    required this.strong,
    required this.tint,
  });

  final Color normal;
  final Color strong;
  final Color tint;
}

class LabelColorType {
  const LabelColorType({
    required this.normal,
    required this.strong,
    required this.neutral,
    required this.alternative,
    required this.assistive,
    required this.disable,
    required this.white,
  });

  final Color normal;
  final Color strong;
  final Color neutral;
  final Color alternative;
  final Color assistive;
  final Color disable;
  final Color white;
}

class BackgroundColorType {
  const BackgroundColorType({
    required this.normal,
    required this.surface,
    required this.alternative,
  });

  final Color normal;
  final Color surface;
  final Color alternative;
}

class LineColorType {
  const LineColorType({
    required this.normal,
    required this.strong,
    required this.neutral,
    required this.alternative,
  });

  final Color normal;
  final Color strong;
  final Color neutral;
  final Color alternative;
}

class StatusColorType {
  const StatusColorType({required this.destructive});

  final Color destructive;
}

class StaticColorType {
  const StaticColorType({required this.white});

  final Color white;
}

class FillColorType {
  const FillColorType({required this.white, required this.grey});

  final Color white;
  final Color grey;
}

class MaterialColorType {
  const MaterialColorType({required this.scrim40});

  final Color scrim40;
}
