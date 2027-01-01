import 'package:flutter/material.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 아래에서 올라오는 시트의 틀. 손잡이·여백·제목과 키보드 자리, 화면이 모자랄 때의 스크롤을 맡는다.
/// 바탕·위 모서리·딤은 테마(`bottomSheetTheme`)가 정한다.
class SheetFrame extends StatelessWidget {
  const SheetFrame({
    super.key,
    required this.title,
    required this.children,
    this.titleGap = 16,
    this.locked = false,
  });

  final String title;
  final List<Widget> children;

  /// 손잡이와 제목 사이(디자인이 시트마다 정한다).
  final double titleGap;

  /// 보낸 요청을 취소할 수 없어 응답을 기다리는 동안 닫지 못하게 한다.
  final bool locked;

  /// [sheet]를 연다. 시트가 닫히며 준 값을 돌려준다.
  static Future<T?> show<T>(BuildContext context, Widget sheet) =>
      showModalBottomSheet<T>(
        context: context,
        isScrollControlled: true,
        builder: (_) => sheet,
      );

  @override
  Widget build(BuildContext context) {
    // 딤·뒤로 가기는 PopScope가, 끌어내리기는 시트보다 안쪽의 GestureDetector가 막는다.
    return PopScope(
      canPop: !locked,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque, // 여백에서 시작한 끌기도 막는다
        onVerticalDragUpdate: locked ? (_) {} : null,
        child: Padding(
          padding:
              MediaQuery.viewInsetsOf(context) +
              const EdgeInsets.fromLTRB(22, 12, 22, 26),
          child: SingleChildScrollView(
            child: SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.color.line.neutral,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  SizedBox(height: titleGap),
                  Text(
                    title,
                    style: context.typo.pageTitle.copyWith(
                      fontSize: 18,
                      letterSpacing: -0.4,
                      color: context.color.label.normal,
                    ),
                  ),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
