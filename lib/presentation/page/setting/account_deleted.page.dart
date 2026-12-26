import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sedae_budget/presentation/page/login/login.view_model.dart';
import 'package:sedae_budget/presentation/page/setting/widget/ink_button.dart';
import 'package:sedae_budget/presentation/presentation.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 회원 탈퇴 완료. 세션 게이트가 보낸다. 뒤로 갈 수 없고, '처음으로'로 확인하면 게이트가 로그인 화면으로 보낸다.
class AccountDeletedPage extends ConsumerWidget {
  const AccountDeletedPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopScope(
      canPop: false,
      child: DefaultLayout(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
          child: Column(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CustomPaint(
                      size: const Size.square(88),
                      painter: _CheckedCoinPainter(
                        face: context.color.background.alternative,
                        ring: context.color.label.disable,
                        check: context.color.label.normal,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      '탈퇴가 완료됐어요',
                      style: context.typo.pageTitle.copyWith(
                        height: 1.3,
                        color: context.color.label.normal,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '지출·수입 기록과 계정 정보를 모두 삭제했어요.\n그동안 함께해 주셔서 감사해요.',
                      textAlign: TextAlign.center,
                      style: context.typo.caption1W500.copyWith(
                        fontSize: 13,
                        height: 1.6,
                        color: context.color.label.neutral,
                      ),
                    ),
                  ],
                ),
              ),
              InkButton(
                label: '처음으로',
                onPressed: () =>
                    ref.read(accountDeletedProvider.notifier).clear(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 색이 빠진 코인: 원 + 점선 링 + 체크. 치수는 디자인의 88px 기준이다.
class _CheckedCoinPainter extends CustomPainter {
  const _CheckedCoinPainter({
    required this.face,
    required this.ring,
    required this.check,
  });

  final Color face;
  final Color ring;
  final Color check;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 88);
    const center = Offset(44, 44);
    canvas.drawCircle(center, 44, Paint()..color = face);

    final dash = Paint()
      ..color = ring
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    const dashes = 32;
    const step = 2 * math.pi / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: 34),
        i * step,
        step * 0.6,
        false,
        dash,
      );
    }

    canvas.drawPath(
      Path()
        ..moveTo(31.5, 44.5)
        ..relativeLineTo(8.8, 8.6)
        ..relativeLineTo(16.4, -17.2),
      Paint()
        ..color = check
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_CheckedCoinPainter old) =>
      old.face != face || old.ring != ring || old.check != check;
}
