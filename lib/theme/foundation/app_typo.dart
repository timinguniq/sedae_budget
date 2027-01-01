part of 'app_theme.dart';

/// 디자인의 글자. 대부분은 굵기와 크기만 정하므로 그대로 적는다: `typo.w600(12.5)`.
/// 따로 주지 않으면 색은 본문색, 자간은 0, 줄 높이는 글꼴 기본값이다.
/// 이름은 디자인이 자간까지 정한 글자와 섹션 제목에만 붙인다.
class AppTypo {
  const AppTypo({required this.fontColor});

  final Color fontColor;

  TextStyle w400(
    double size, {
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _style(FontWeight.w400, size, color, height, letterSpacing);

  TextStyle w500(
    double size, {
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _style(FontWeight.w500, size, color, height, letterSpacing);

  TextStyle w600(
    double size, {
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _style(FontWeight.w600, size, color, height, letterSpacing);

  TextStyle w700(
    double size, {
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _style(FontWeight.w700, size, color, height, letterSpacing);

  TextStyle w800(
    double size, {
    Color? color,
    double? height,
    double? letterSpacing,
  }) => _style(FontWeight.w800, size, color, height, letterSpacing);

  /// 화면 제목. 예: "이번 달 요약", "내역"
  TextStyle get pageTitle => w800(21, letterSpacing: -0.5);

  /// 카드 섹션 제목. 예: "또래 중 내 지출 순위"
  TextStyle get sectionTitle => w700(13.5);

  /// 설정 계열 화면의 목록 라벨. 예: "화면", "한눈에 보기"
  TextStyle get sectionLabel => w700(11, letterSpacing: 0.5);

  /// 큰 금액. 예: 홈 총지출 ₩1,920,000
  TextStyle get amountDisplay => w800(31, letterSpacing: -0.9);

  /// 그다음 크기의 수치. 예: 홈 "많이 쓰는 쪽 34%"
  TextStyle get amountDisplaySmall => w800(25, letterSpacing: -0.5);

  /// 입력 화면의 금액.
  TextStyle get amountHero => w800(42, letterSpacing: -1.5);

  /// 자간과 줄 높이를 비워 두면 Material 기본 글자의 값(0.25, 1.43)이 섞이므로 기본값을 적는다.
  TextStyle _style(
    FontWeight weight,
    double size,
    Color? color,
    double? height,
    double? letterSpacing,
  ) => TextStyle(
    fontFamily: 'Pretendard',
    color: color ?? fontColor,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: letterSpacing ?? 0,
    height: height ?? kTextHeightNone,
    decoration: TextDecoration.none,
  );
}
