import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sedae_budget/presentation/page/login/login.view_model.dart';
import 'package:sedae_budget/presentation/page/setting/widget/ink_button.dart';
import 'package:sedae_budget/presentation/widget/common/failure_message.dart';
import 'package:sedae_budget/presentation/widget/common/user_action_runner.dart';
import 'package:sedae_budget/presentation/widget/layout/sheet_frame.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 회원 탈퇴 최종 확인 바텀시트. 취소하거나 딤을 누르면 닫힌다.
/// 탈퇴에 성공하면 세션 게이트가 완료 화면으로 보내고, 실패하면 시트 안에 이유를 보인다.
class AccountDeleteSheet extends ConsumerStatefulWidget {
  const AccountDeleteSheet({super.key, required this.recordCount});

  /// 지워질 거래의 수. 모르면(읽는 중·실패) null이고 숫자 없이 안내한다.
  final int? recordCount;

  static Future<void> show(BuildContext context, {required int? recordCount}) =>
      SheetFrame.show(context, AccountDeleteSheet(recordCount: recordCount));

  @override
  ConsumerState<AccountDeleteSheet> createState() => _AccountDeleteSheetState();
}

class _AccountDeleteSheetState extends ConsumerState<AccountDeleteSheet>
    with UserActionRunner {
  String? _error;

  Future<void> _delete() {
    setState(() => _error = null);
    return runAction(
      UserAction.deleteAccount,
      () => ref.read(authProvider.notifier).deleteAccount(),
      onFailure: (message) => setState(() => _error = message),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.recordCount;
    final records = count == null ? '지출·수입 기록' : '지출·수입 기록 $count건';
    return SheetFrame(
      title: '정말 탈퇴하시겠어요?',
      titleGap: 18,
      locked: busy, // 이미 보낸 탈퇴는 취소할 수 없다
      children: [
        const SizedBox(height: 8),
        Text(
          '$records과 계정 정보가 바로 삭제돼요.\n삭제한 뒤에는 되돌릴 수 없어요.',
          style: context.typo.caption1W500.copyWith(
            fontSize: 13,
            height: 1.55,
            color: context.color.label.neutral,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: context.typo.caption1W500.copyWith(
              color: context.color.status.destructive,
            ),
          ),
        ],
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                key: const Key('account-delete-cancel'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: context.color.background.surface,
                  foregroundColor: context.color.label.normal,
                  side: BorderSide(
                    color: context.color.line.normal,
                    width: 1.5,
                  ),
                  minimumSize: const Size.fromHeight(54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: context.typo.body1W600.copyWith(
                    fontWeight: context.typo.bold,
                  ),
                ),
                onPressed: busy ? null : () => Navigator.of(context).pop(),
                child: const Text('취소'),
              ),
            ),
            const SizedBox(width: 9),
            Expanded(
              child: InkButton(
                key: const Key('account-delete-confirm'),
                label: '탈퇴하기',
                onPressed: busy ? null : _delete,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
