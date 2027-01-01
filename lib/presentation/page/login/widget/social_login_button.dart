import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/login/widget/apple_logo.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 디자인 소셜 로그인 버튼: h54 / r14 / 좌측 로고 + 중앙 라벨 700·15.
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
    final dark = Theme.of(context).brightness == Brightness.dark;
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
            logo: _svg('kakao', 22),
          ),
          AuthProvider.naver => _logoButton(
            context,
            bg: const Color(0xFF03C75A),
            fg: Colors.white,
            logo: _svg('naver', 18),
          ),
          AuthProvider.google => _logoButton(
            context,
            bg: Colors.white,
            fg: Palette.labelNormal,
            border: const Color(0xFFE6E0D6),
            logo: _svg('google', 20),
          ),
          // Apple 규정: 색은 흑백만 쓰고 어두운 바탕에서는 흰 버튼이다.
          // 문구도 정해져 있어 '시작하기'를 쓸 수 없다.
          AuthProvider.apple => _logoButton(
            context,
            bg: dark ? Colors.white : Colors.black,
            fg: dark ? Colors.black : Colors.white,
            logo: AppleLogo(size: 22, white: !dark),
            action: '계속하기',
          ),
        },
      ),
    );
  }

  Widget _svg(String asset, double size) => SvgPicture.asset(
    'asset/icon/social/$asset.svg',
    width: size,
    height: size,
  );

  Widget _logoButton(
    BuildContext context, {
    required Color bg,
    required Color fg,
    Color? border,
    required Widget logo,
    String action = '시작하기',
  }) {
    return Semantics(
      button: true,
      child: Material(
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
                Positioned(left: 19, child: logo),
                Text(
                  '${provider.label}로 $action',
                  style: context.typo.body2W600.copyWith(
                    fontWeight: context.typo.bold,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
