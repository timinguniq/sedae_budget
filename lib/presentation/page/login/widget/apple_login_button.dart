import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// iOS가 그리는 기본 Apple 로그인 버튼(`ios/Runner/AppleLoginButton.swift`). iOS 앱에서만 쓴다.
///
/// Apple은 로고와 문구를 직접 만들지 못하게 하고, 공식 로고 파일은 재배포를 제한해 저장소에 둘 수 없다.
/// 그래서 모양은 iOS에 맡기고 누르는 것만 여기서 받는다.
class AppleLoginButton extends StatelessWidget {
  const AppleLoginButton({
    super.key,
    required this.radius,
    required this.onTap,
  });

  final double radius;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // 어두운 바탕에는 흰 버튼을 쓴다(Apple 규정).
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: 'Apple로 계속하기',
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: UiKitView(
              // 만든 뒤에는 색을 바꿀 수 없어, 테마가 바뀌면 새로 만든다.
              key: ValueKey(dark),
              viewType: 'sedae_budget/apple_login_button',
              creationParams: {'dark': dark, 'cornerRadius': radius},
              creationParamsCodec: const StandardMessageCodec(),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
        ],
      ),
    );
  }
}
