import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/legal/legal_content.dart';
import 'package:sedae_budget/presentation/page/login/login.view_model.dart';
import 'package:sedae_budget/presentation/presentation.dart';
import 'package:sedae_budget/theme/theme.dart';

class SettingPage extends ConsumerWidget {
  const SettingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider).value;
    return DefaultLayout(
      child: Column(
        children: [
          // 헤더: ‹ 원형 버튼 + "설정" 800·20
          const ScreenHeader(title: '설정'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
              children: [
                const ProfileCard(),
                const SectionLabel('화면', top: 22),
                ThemeModeSelector(
                  value: ref.watch(themeModeProvider),
                  onChanged: (m) =>
                      ref.read(themeModeProvider.notifier).select(m),
                ),
                const SectionLabel('일반', top: 20),
                DividedCard(
                  indent: 17,
                  rows: [
                    Consumer(
                      builder: (context, ref, _) {
                        final customs = ref
                            .watch(customCategoriesProvider)
                            .value;
                        return SettingsTile(
                          key: const Key('category-manage-tile'),
                          label: '카테고리 관리',
                          value:
                              '기본 ${BudgetCategory.values.length}'
                              '${customs == null ? '' : ' · 내 ${customs.length}'}',
                          onTap: () => context.openCategoryManage(),
                        );
                      },
                    ),
                    SettingsTile(
                      label: '앱 버전',
                      value: version == null ? '...' : 'v$version',
                    ),
                    SettingsTile(
                      label: '이용약관 · 개인정보',
                      onTap: () => context.openLegal(LegalTab.terms),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const LogoutButton(),
                const SizedBox(height: 6),
                const _AccountDeleteLink(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 맨 아래의 회원 탈퇴 링크(500·12.5 밑줄). [LogoutButton]처럼 로그인 상태일 때만 표시.
class _AccountDeleteLink extends ConsumerWidget {
  const _AccountDeleteLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedOut = ref.watch(authProvider).value?.user == null;
    if (signedOut) return const SizedBox.shrink();
    final color = context.color.label.alternative;
    return Center(
      child: TextButton(
        onPressed: () => context.openAccountDelete(),
        child: Text(
          '회원 탈퇴',
          style: context.typo
              .w500(12.5, color: color)
              .copyWith(
                decoration: TextDecoration.underline,
                decorationColor: color,
              ),
        ),
      ),
    );
  }
}
