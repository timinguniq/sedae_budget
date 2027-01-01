import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/presentation/page/login/widget/apple_login_button.dart';
import 'package:sedae_budget/presentation/page/login/widget/social_login_button.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../../helper/fake_platform_views.dart';

void main() {
  Widget app(Brightness brightness, {VoidCallback? onTap}) => MaterialApp(
    theme: materialTheme(
      brightness == Brightness.dark ? DarkTheme() : LightTheme(),
    ),
    home: Scaffold(
      body: AppleLoginButton(
        radius: SocialLoginButton.radius,
        onTap: onTap ?? () {},
      ),
    ),
  );

  testWidgets('iOS 기본 버튼을 다른 로그인 버튼과 같은 모서리로 그린다', (t) async {
    final views = FakePlatformViews.install();

    await t.pumpWidget(app(Brightness.light));
    await t.pump();

    expect(views.created.single.viewType, 'sedae_budget/apple_login_button');
    expect(views.created.single.params, {
      'dark': false,
      'cornerRadius': SocialLoginButton.radius,
    });
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  // Apple 규정: 어두운 바탕에 검은 버튼을 쓰지 않는다. 네이티브 뷰는 만든 뒤 색을 바꿀 수 없어 다시 만든다.
  testWidgets('테마가 바뀌면 그 밝기의 버튼으로 다시 만든다', (t) async {
    final views = FakePlatformViews.install();

    await t.pumpWidget(app(Brightness.light));
    await t.pump();
    await t.pumpWidget(app(Brightness.dark));
    await t.pumpAndSettle();

    expect(views.created.map((v) => v.params['dark']), [false, true]);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('누르면 onTap을 부르고, 스크린 리더에는 버튼 하나로 읽힌다', (t) async {
    FakePlatformViews.install();
    final semantics = t.ensureSemantics();
    var taps = 0;

    await t.pumpWidget(app(Brightness.light, onTap: () => taps++));
    await t.pump();

    await t.tap(find.byType(AppleLoginButton));
    expect(taps, 1);
    expect(
      t.getSemantics(find.bySemanticsLabel('Apple로 계속하기')),
      matchesSemantics(
        label: 'Apple로 계속하기',
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
      ),
    );
    semantics.dispose();
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
