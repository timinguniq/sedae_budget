import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/setting/widget/provider_badge.dart';
import 'package:sedae_budget/theme/theme.dart';

void main() {
  testWidgets('ProviderBadge shows each provider label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              ProviderBadge(provider: AuthProvider.kakao),
              ProviderBadge(provider: AuthProvider.naver),
              ProviderBadge(provider: AuthProvider.google),
              ProviderBadge(provider: AuthProvider.apple),
            ],
          ),
        ),
      ),
    );
    for (final p in AuthProvider.values) {
      expect(find.text(p.label), findsOneWidget);
    }
  });

  // Apple 배지는 테마 색을 쓴다. 두 밝기 모두에서 글자가 읽혀야 한다.
  for (final theme in [LightTheme(), DarkTheme()]) {
    testWidgets('Apple 배지 글자는 ${theme.brightness.name}에서 읽힌다', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: materialTheme(theme),
          home: const Scaffold(
            body: Center(child: ProviderBadge(provider: AuthProvider.apple)),
          ),
        ),
      );

      final box = tester.widget<Container>(
        find.descendant(
          of: find.byType(ProviderBadge),
          matching: find.byType(Container),
        ),
      );
      final bg = (box.decoration! as BoxDecoration).color!.computeLuminance();
      final fg = tester
          .widget<Text>(find.text('Apple'))
          .style!
          .color!
          .computeLuminance();
      final contrast = (max(bg, fg) + 0.05) / (min(bg, fg) + 0.05);
      expect(contrast, greaterThan(4.5));
    });
  }
}
