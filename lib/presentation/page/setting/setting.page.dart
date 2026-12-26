import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
                _sectionLabel(context, '화면', top: 22),
                ThemeModeSelector(
                  value: ref.watch(themeModeProvider),
                  onChanged: (m) =>
                      ref.read(themeModeProvider.notifier).select(m),
                ),
                _sectionLabel(context, '일반', top: 20),
                SurfaceCard(
                  padding: EdgeInsets.zero,
                  clip: true,
                  child: Column(
                    children: [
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
                            onTap: () =>
                                context.push(RoutePath.categoryManage.path),
                          );
                        },
                      ),
                      _divider(context),
                      SettingsTile(
                        label: '앱 버전',
                        value: version == null ? '...' : 'v$version',
                      ),
                      _divider(context),
                      SettingsTile(
                        label: '이용약관 · 개인정보',
                        onTap: () => context.push(
                          RoutePath.terms.path,
                          extra: LegalTab.terms,
                        ),
                      ),
                    ],
                  ),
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

  /// 섹션 라벨 700·11 assistive, letterSpacing .5 (디자인 margin: top 4px 9px)
  Widget _sectionLabel(
    BuildContext context,
    String text, {
    required double top,
  }) => Padding(
    padding: EdgeInsets.fromLTRB(4, top, 4, 9),
    child: Text(
      text,
      style: context.typo.caption2W600.copyWith(
        fontSize: 11,
        fontWeight: context.typo.bold,
        letterSpacing: 0.5,
        color: context.color.label.assistive,
      ),
    ),
  );

  Widget _divider(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 17),
    child: Container(height: 1, color: context.color.line.alternative),
  );
}

/// 맨 아래의 회원 탈퇴 링크(500·12.5 밑줄). [LogoutButton]처럼 로그인 상태일 때만 표시.
class _AccountDeleteLink extends ConsumerWidget {
  const _AccountDeleteLink();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(authProvider).value == null) return const SizedBox.shrink();
    final color = context.color.label.alternative;
    return Center(
      child: TextButton(
        onPressed: () => context.push(RoutePath.accountDelete.path),
        child: Text(
          '회원 탈퇴',
          style: context.typo.caption1W500.copyWith(
            fontSize: 12.5,
            color: color,
            decoration: TextDecoration.underline,
            decorationColor: color,
          ),
        ),
      ),
    );
  }
}
