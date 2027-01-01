import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sedae_budget/presentation/page/login/login.view_model.dart';
import 'package:sedae_budget/presentation/page/setting/account_delete.view_model.dart';
import 'package:sedae_budget/presentation/page/setting/widget/account_delete_sheet.dart';
import 'package:sedae_budget/presentation/page/setting/widget/ink_button.dart';
import 'package:sedae_budget/presentation/presentation.dart';
import 'package:sedae_budget/theme/theme.dart';

/// 회원 탈퇴 안내. 설정에서 push로 연다. 지워지는 것과 남는 것을 보여주고, 동의해야 최종 확인
/// ([AccountDeleteSheet])을 열 수 있다. 건수를 읽지 못해도 숫자만 빠지고 탈퇴는 할 수 있다.
class AccountDeletePage extends ConsumerStatefulWidget {
  const AccountDeletePage({super.key});

  @override
  ConsumerState<AccountDeletePage> createState() => _AccountDeletePageState();
}

class _AccountDeletePageState extends ConsumerState<AccountDeletePage> {
  bool _agreed = false;

  @override
  Widget build(BuildContext context) {
    return DefaultLayout(
      child: Column(
        children: [
          const ScreenHeader(title: '회원 탈퇴'),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '탈퇴하면 내 기록이\n모두 삭제돼요',
                    style: context.typo.pageTitle.copyWith(
                      height: 1.3,
                      color: context.color.label.normal,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    '바로 처리되고, 다시 가입해도 되돌릴 수 없어요.',
                    style: context.typo.caption1W500.copyWith(
                      fontSize: 13,
                      height: 1.5,
                      color: context.color.label.neutral,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 24, 4, 9),
                    child: Text(
                      '삭제되는 정보',
                      style: context.typo.caption2W600.copyWith(
                        fontSize: 11,
                        fontWeight: context.typo.bold,
                        letterSpacing: 0.5,
                        color: context.color.label.neutral,
                      ),
                    ),
                  ),
                  const _DeletedCard(),
                  const SizedBox(height: 10),
                  const _KeptCard(),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 22, 26),
            child: Column(
              children: [
                _AgreeCheck(
                  value: _agreed,
                  onChanged: (v) => setState(() => _agreed = v),
                ),
                const SizedBox(height: 8),
                InkButton(
                  key: const Key('account-delete-button'),
                  label: '탈퇴하기',
                  onPressed: _agreed
                      ? () => AccountDeleteSheet.show(
                          context,
                          recordCount: ref
                              .read(accountRecordCountProvider)
                              .value,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 지워지는 것: 계정·거래·사용자 카테고리·프로필.
class _DeletedCard extends ConsumerWidget {
  const _DeletedCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).value?.user;
    final records = ref.watch(accountRecordCountProvider).value;
    final customs = ref.watch(customCategoriesProvider).value;
    return SurfaceCard(
      padding: const EdgeInsets.symmetric(horizontal: 17),
      child: Column(
        children: [
          // 탈퇴한 직후 완료 화면으로 바뀌는 동안에는 사용자가 없다.
          if (user != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: _MascotRow(
                mascot: const MascotDongle(size: 38),
                title: '${user.nickname} 님 계정',
                subtitle: '닉네임 · 이메일 · 로그인 연결',
                trailing: ProviderBadge(provider: user.provider),
              ),
            ),
          _InfoRow(
            label: '지출·수입 기록',
            value: records == null ? '' : '$records건',
          ),
          _InfoRow(
            label: '내 카테고리',
            value: customs == null ? '' : '${customs.length}개',
          ),
          const _InfoRow(label: '프로필', value: '나이대 · 월 소득'),
        ],
      ),
    );
  }
}

/// 남는 것: 이미 합산된 또래 통계.
class _KeptCard extends StatelessWidget {
  const _KeptCard();

  @override
  Widget build(BuildContext context) => SurfaceCard(
    padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 14),
    child: _MascotRow(
      mascot: MascotDongle(
        size: 38,
        faceColor: context.color.line.neutral,
        featureColor: context.color.label.neutral,
        ring: false,
      ),
      title: '이미 합산된 또래 통계는 남아요',
      subtitle: '누구의 기록인지 알아볼 수 없는 값이에요.',
    ),
  );
}

/// 마스코트 38 + 제목 700·14 / 설명 500·11.5 (+ 오른쪽 자리).
class _MascotRow extends StatelessWidget {
  const _MascotRow({
    required this.mascot,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final Widget mascot;
  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      mascot,
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: context.typo.label2W600.copyWith(
                fontWeight: context.typo.bold,
                color: context.color.label.normal,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: context.typo.caption1W500.copyWith(
                fontSize: 11.5,
                color: context.color.label.neutral,
              ),
            ),
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 12), trailing!],
    ],
  );
}

/// 위에 구분선이 있는 라벨 600·13.5 + 값 600·12.5.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 14),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: context.color.line.alternative)),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: context.typo.label2W600.copyWith(
            fontSize: 13.5,
            color: context.color.label.normal,
          ),
        ),
        Text(
          value,
          style: context.typo.caption1W600.copyWith(
            fontSize: 12.5,
            color: context.color.label.neutral,
          ),
        ),
      ],
    ),
  );
}

/// 동의 체크박스 줄: 22px r7 상자(켜면 코랄 + 흰 체크). 줄 전체(높이 44)를 누를 수 있다.
class _AgreeCheck extends StatelessWidget {
  const _AgreeCheck({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    key: const Key('account-delete-agree'),
    child: Semantics(
      checked: value,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        behavior: HitTestBehavior.opaque,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  color: value
                      ? context.color.primary.normal
                      : context.color.background.surface,
                  border: Border.all(
                    color: value
                        ? context.color.primary.normal
                        : context.color.label.alternative,
                    width: 1.5,
                  ),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: value
                    ? Icon(
                        Icons.check_rounded,
                        size: 16,
                        color: context.color.static.white,
                      )
                    : null,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '안내를 모두 확인했고, 탈퇴에 동의해요.',
                  style: context.typo.caption1W600.copyWith(
                    fontSize: 13,
                    color: context.color.label.normal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
