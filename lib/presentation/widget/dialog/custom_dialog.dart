import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sedae_budget/theme/theme.dart';

class CDialog<T> extends StatelessWidget {
  const CDialog({
    super.key,
    required this.title,
    required this.description,
    required this.buttons,
    this.direction = Axis.vertical,
  });

  final String title;
  final String description;
  final List<CDialogButton<T>> buttons;
  final Axis direction;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      backgroundColor: context.color.fill.white,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 30), // 상단 여백
                /// 타이틀
                Text(title, style: context.typo.w600(24)),

                const SizedBox(height: 30), // 간격
                /// 설명
                Text(
                  description,
                  style: context.typo.w500(
                    18,
                    color: context.color.label.normal,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),

          /// 버튼
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
            child: LayoutBuilder(
              builder: (_, constraints) {
                assert(buttons.length <= 2, '버튼은 최대 2개까지만 지원합니다.');
                const spacer = 16.0;

                return direction == Axis.vertical
                    ? Column(
                        children: [
                          /// 상단 버튼
                          _Button(item: buttons[0]),

                          /// 하단 버튼
                          if (buttons.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(top: spacer),
                              child: _Button(item: buttons[1]),
                            ),
                        ],
                      )
                    : Row(
                        children: [
                          /// 왼쪽 버튼
                          SizedBox(
                            width: (constraints.maxWidth - spacer) / 2,
                            child: _Button(item: buttons[0]),
                          ),

                          /// 오른쪽 버튼
                          if (buttons.length > 1)
                            Padding(
                              padding: const EdgeInsets.only(left: spacer),
                              child: SizedBox(
                                width: (constraints.maxWidth - spacer) / 2,
                                child: _Button(item: buttons[1]),
                              ),
                            ),
                        ],
                      );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Button<T> extends StatelessWidget {
  const _Button({super.key, required this.item});

  final CDialogButton item;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        // 색을 따로 준 버튼(닫기·취소)은 코랄 그림자를 드리우지 않는다.
        style: item.color == null
            ? null
            : FilledButton.styleFrom(
                backgroundColor: item.color,
                foregroundColor: item.labelColor,
                elevation: 0,
              ),
        onPressed: () => context.pop<T>(item.result),
        child: Text(item.label),
      ),
    );
  }
}

class CDialogButton<T> {
  CDialogButton({
    required this.label,
    this.labelColor,
    required this.result,
    this.color,
  });

  final String label;
  final Color? labelColor;
  final T result;
  final Color? color;
}
