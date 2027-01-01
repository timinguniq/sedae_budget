import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helper/app_tester.dart';

void main() {
  late BuildContext context;
  final probe = Builder(
    builder: (c) {
      context = c;
      return const SizedBox();
    },
  );

  // 사용자 결정(2026-10-24): 앱은 기기의 글자 크기 설정을 따르지 않는다.
  testWidgets('기기의 글자 크기를 키워도 화면의 글자 크기는 그대로다', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

    await t.pumpPart(probe);

    expect(MediaQuery.textScalerOf(context), TextScaler.noScaling);
  });

  testWidgets('기기 언어가 영어여도 한국어로 그린다', (t) async {
    t.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);

    await t.pumpPart(probe);

    expect(Localizations.localeOf(context), const Locale('ko'));
    expect(MaterialLocalizations.of(context).cancelButtonLabel, '취소');
  });

  testWidgets('고른 테마 모드로 그린다', (t) async {
    await t.pumpPart(probe);
    expect(Theme.of(context).brightness, Brightness.light);

    await t.pumpPart(probe, dark: true);
    await t.pumpAndSettle();
    expect(Theme.of(context).brightness, Brightness.dark);
  });
}
