import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/login/widget/apple_login_button.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 디자인 소셜 로그인 버튼: h54 / r14 / 좌측 SVG 로고 + 중앙 라벨 700·15.
/// Apple은 같은 크기로 iOS 기본 버튼([AppleLoginButton])을 띄운다.
class SocialLoginButton extends StatelessWidget {
  const SocialLoginButton({
    super.key,
    required this.provider,
    required this.onTap,
  });

  final AuthProvider provider;
  final VoidCallback onTap;

  static const double height = 54;
  static const double radius = 14;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: SizedBox(
        width: double.infinity,
        height: height,
        child: switch (provider) {
          AuthProvider.kakao => _logoButton(
            context,
            bg: const Color(0xFFFEE500),
            fg: const Color(0xFF1A1700),
            asset: 'kakao',
            logoSize: 22,
          ),
          AuthProvider.naver => _logoButton(
            context,
            bg: const Color(0xFF03C75A),
            fg: Colors.white,
            asset: 'naver',
            logoSize: 18,
          ),
          AuthProvider.google => _logoButton(
            context,
            bg: Colors.white,
            fg: Palette.labelNormal,
            border: const Color(0xFFE6E0D6),
            asset: 'google',
            logoSize: 20,
          ),
          AuthProvider.apple => AppleLoginButton(radius: radius, onTap: onTap),
        },
      ),
    );
  }

  Widget _logoButton(
    BuildContext context, {
    required Color bg,
    required Color fg,
    Color? border,
    required String asset,
    required double logoSize,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(radius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            border: border == null
                ? null
                : Border.all(color: border, width: 1.5),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                left: 19,
                child: SvgPicture.asset(
                  'asset/icon/social/$asset.svg',
                  width: logoSize,
                  height: logoSize,
                ),
              ),
              Text(
                '${provider.label}로 시작하기',
                style: context.typo.body2W600.copyWith(
                  fontWeight: context.typo.bold,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
