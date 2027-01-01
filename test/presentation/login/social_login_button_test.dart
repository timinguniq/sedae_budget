import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/login/widget/apple_logo.dart';
import 'package:sedae_budget/presentation/page/login/widget/social_login_button.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../../helper/fake_platform_views.dart';

void main() {
  testWidgets('each provider renders label + svg logo and fires onTap', (
    t,
  ) async {
    AuthProvider? tapped;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final p in [
                AuthProvider.kakao,
                AuthProvider.naver,
                AuthProvider.google,
              ])
                SocialLoginButton(provider: p, onTap: () => tapped = p),
            ],
          ),
        ),
      ),
    );
    await t.pump();

    expect(find.byType(SvgPicture), findsNWidgets(3));
    expect(find.text('네이버로 시작하기'), findsOneWidget);
    expect(
      t.getSize(find.byType(SocialLoginButton).first).height,
      SocialLoginButton.height + 11,
    );

    await t.tap(find.text('Google로 시작하기'));
    expect(tapped, AuthProvider.google);
  });

  group('Apple', () {
    const iOS = TargetPlatformVariant({TargetPlatform.iOS});

    Widget app(Brightness brightness, {VoidCallback? onTap}) => MaterialApp(
      theme: materialTheme(
        brightness == Brightness.dark ? DarkTheme() : LightTheme(),
      ),
      home: Scaffold(
        body: Column(
          children: [
            SocialLoginButton(provider: AuthProvider.kakao, onTap: () {}),
            SocialLoginButton(
              provider: AuthProvider.apple,
              onTap: onTap ?? () {},
            ),
          ],
        ),
      ),
    );

    Color buttonColor(WidgetTester t) => t
        .widget<Material>(
          find
              .ancestor(
                of: find.text('Apple로 계속하기'),
                matching: find.byType(Material),
              )
              .first,
        )
        .color!;

    Color titleColor(WidgetTester t) =>
        t.widget<Text>(find.text('Apple로 계속하기')).style!.color!;

    testWidgets('로고 자리와 글자 모양이 위의 카카오 버튼과 같다', (t) async {
      FakePlatformViews.install();
      await t.pumpWidget(app(Brightness.light));
      await t.pump();

      final logo = t.getRect(find.byType(AppleLogo));
      final kakaoLogo = t.getRect(find.byType(SvgPicture));
      expect(logo.left, kakaoLogo.left);
      expect(logo.height, kakaoLogo.height);

      final title = find.text('Apple로 계속하기');
      final kakaoTitle = find.text('카카오로 시작하기');
      expect(t.getCenter(title).dx, t.getCenter(kakaoTitle).dx);
      expect(t.getCenter(title).dy, logo.center.dy);
      final style = t.widget<Text>(title).style!;
      expect(
        style.copyWith(color: Colors.red),
        t.widget<Text>(kakaoTitle).style!.copyWith(color: Colors.red),
      );
    }, variant: iOS);

    // Apple 규정: 검은 버튼에 흰 로고·글자, 어두운 바탕에서는 그 반대.
    // 네이티브 뷰는 만든 뒤 색을 바꿀 수 없어 다시 만든다.
    testWidgets('테마가 바뀌면 버튼·글자·로고 색이 함께 뒤집힌다', (t) async {
      final views = FakePlatformViews.install();

      await t.pumpWidget(app(Brightness.light));
      await t.pump();
      expect(buttonColor(t), Colors.black);
      expect(titleColor(t), Colors.white);

      await t.pumpWidget(app(Brightness.dark));
      await t.pumpAndSettle();
      expect(buttonColor(t), Colors.white);
      expect(titleColor(t), Colors.black);

      expect(views.created.map((v) => v.viewType).toSet(), {
        'sedae_budget/apple_logo',
      });
      expect(views.created.map((v) => v.params['white']), [true, false]);
    }, variant: iOS);

    // 네이티브 뷰는 그냥 두면 그 위를 누른 손가락을 가져간다.
    testWidgets('로고를 눌러도 onTap을 부른다', (t) async {
      FakePlatformViews.install();
      var taps = 0;
      await t.pumpWidget(app(Brightness.light, onTap: () => taps++));
      await t.pump();

      await t.tapAt(t.getCenter(find.byType(AppleLogo)));
      expect(taps, 1);
      await t.tap(find.text('Apple로 계속하기'));
      expect(taps, 2);
    }, variant: iOS);
  });

  // 이전에는 버튼 표시가 없어 VoiceOver가 일반 글자로 읽었다.
  testWidgets('스크린 리더에는 저마다 버튼 하나로 읽힌다', (t) async {
    FakePlatformViews.install();
    final semantics = t.ensureSemantics();
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              for (final p in AuthProvider.values)
                SocialLoginButton(provider: p, onTap: () {}),
            ],
          ),
        ),
      ),
    );
    await t.pump();

    for (final title in [
      '카카오로 시작하기',
      '네이버로 시작하기',
      'Google로 시작하기',
      'Apple로 계속하기',
    ]) {
      expect(
        t.getSemantics(find.text(title)),
        isSemantics(label: title, isButton: true, hasTapAction: true),
      );
    }
    semantics.dispose();
  }, variant: const TargetPlatformVariant({TargetPlatform.iOS}));
}
