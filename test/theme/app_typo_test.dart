// test/theme/app_typo_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../helper/app_tester.dart';

void main() {
  const ink = Color(0xFF2B2724);
  const typo = AppTypo(fontColor: ink);

  test('굵기와 크기를 그대로 받고, 자간과 줄 높이는 글꼴 기본값을 쓴다', () {
    final styles = {
      FontWeight.w400: typo.w400(12.5),
      FontWeight.w500: typo.w500(12.5),
      FontWeight.w600: typo.w600(12.5),
      FontWeight.w700: typo.w700(12.5),
      FontWeight.w800: typo.w800(12.5),
    };
    for (final MapEntry(key: weight, value: style) in styles.entries) {
      expect(style.fontWeight, weight);
      expect(style.fontSize, 12.5);
      expect(style.fontFamily, 'Pretendard');
      expect(style.color, ink);
      expect(style.letterSpacing, 0);
      expect(style.height, kTextHeightNone);
      expect(style.decoration, TextDecoration.none);
    }
  });

  test('색·줄 높이·자간을 주면 그 값을 쓴다', () {
    final style = typo.w500(
      13,
      color: Palette.coralSoft,
      height: 1.5,
      letterSpacing: 0.3,
    );
    expect(style.color, Palette.coralSoft);
    expect(style.height, 1.5);
    expect(style.letterSpacing, 0.3);
  });

  test('이름이 있는 글자는 디자인이 자간까지 정한 것이다', () {
    (FontWeight?, double?, double?, double?) spec(TextStyle s) =>
        (s.fontWeight, s.fontSize, s.letterSpacing, s.height);

    expect(spec(typo.pageTitle), (
      FontWeight.w800,
      21.0,
      -0.5,
      kTextHeightNone,
    ));
    expect(spec(typo.sectionTitle), (
      FontWeight.w700,
      13.5,
      0.0,
      kTextHeightNone,
    ));
    expect(spec(typo.sectionLabel), (
      FontWeight.w700,
      11.0,
      0.5,
      kTextHeightNone,
    ));
    expect(spec(typo.amountDisplay), (
      FontWeight.w800,
      31.0,
      -0.9,
      kTextHeightNone,
    ));
    expect(spec(typo.amountDisplaySmall), (
      FontWeight.w800,
      25.0,
      -0.5,
      kTextHeightNone,
    ));
    expect(spec(typo.amountHero), (
      FontWeight.w800,
      42.0,
      -1.5,
      kTextHeightNone,
    ));
  });

  // Scaffold 안의 Text는 Material 기본 글자(자간 0.25, 줄 높이 1.43)를 물려받는다.
  testWidgets('Material 기본 글자의 자간·줄 높이가 섞이지 않는다', (t) async {
    const text = '또래보다 조금 더 썼어요';
    await t.pumpPart(Text(text, style: typo.w600(20)));

    final alone = TextPainter(
      text: const TextSpan(
        text: text,
        style: TextStyle(
          fontFamily: 'Pretendard',
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    expect(t.getSize(find.text(text)), alone.size);
  });
}
