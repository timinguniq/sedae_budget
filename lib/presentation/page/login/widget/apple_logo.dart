import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Apple 로그인 버튼의 로고. iOS에 들어 있는 `apple.logo` 심볼을 iOS가 그린다
/// (`ios/Runner/AppleLogo.swift`). iOS 앱에서만 쓴다.
///
/// Apple은 로고를 직접 만들지 못하게 하고, 공식 로고 파일은 재배포를 제한해 저장소에 둘 수 없다.
/// 이 심볼은 Sign in with Apple을 가리킬 때만, 모양을 바꾸지 않고 쓸 수 있다.
class AppleLogo extends StatelessWidget {
  const AppleLogo({super.key, required this.size, required this.white});

  final double size;

  /// 흰 로고인지. 아니면 검은 로고다(Apple이 허용하는 두 가지 색).
  final bool white;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      // 로고를 눌러도 버튼이 받는다.
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: UiKitView(
            // 만든 뒤에는 색을 바꿀 수 없어, 색이 바뀌면 새로 만든다.
            key: ValueKey(white),
            viewType: 'sedae_budget/apple_logo',
            creationParams: {'white': white},
            creationParamsCodec: const StandardMessageCodec(),
          ),
        ),
      ),
    );
  }
}
