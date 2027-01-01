import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/budget/budget_home.page.dart';
import 'package:sedae_budget/presentation/page/budget/category_analysis.page.dart';
import 'package:sedae_budget/presentation/page/budget/category_manage.page.dart';
import 'package:sedae_budget/presentation/page/budget/transaction_edit.page.dart';
import 'package:sedae_budget/presentation/page/budget/transaction_list.page.dart';
import 'package:sedae_budget/presentation/page/budget/widget/top_category_card.dart';
import 'package:sedae_budget/presentation/page/compare/compare.page.dart';
import 'package:sedae_budget/presentation/page/legal/legal.page.dart';
import 'package:sedae_budget/presentation/page/legal/legal_content.dart';
import 'package:sedae_budget/presentation/page/setting/account_delete.page.dart';
import 'package:sedae_budget/presentation/page/setting/profile_edit.page.dart';
import 'package:sedae_budget/presentation/presentation.dart';
import 'package:sedae_budget/theme/theme.dart';

import '../../helper/fakes.dart';

const _profile = UserProfile(
  ageGroup: AgeGroup.thirties,
  monthlyIncome: 3000000,
);

/// 이번 달 첫날의 지출 둘. 화면이 누른 거래를 여는지 보려고 둘을 둔다.
List<Transaction> _taxiAndLunch() {
  final now = DateTime.now();
  return [
    for (final (memo, amount, base) in [
      ('택시', 4321, BudgetCategory.transport),
      ('점심', 9876, BudgetCategory.diningOut),
    ])
      Transaction.create(
        amount: amount,
        base: base,
        date: DateTime(now.year, now.month),
        type: TransactionType.expense,
        memo: memo,
      ),
  ];
}

/// 앱의 화면에서 사용자가 누르는 그대로 다른 화면을 연다. 어느 경로에 무엇을 넘겼는지는 열린 화면으로 본다.
void main() {
  setUp(
    () => PackageInfo.setMockInitialValues(
      appName: 'sedae',
      packageName: 'com.sedae.budget',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
    ),
  );

  Future<void> bootHome(WidgetTester t) async {
    final server = await t.seedServer(
      profile: _profile,
      transactions: _taxiAndLunch(),
    );
    // 홈의 최근 내역까지 한 화면에 들어오는 높이.
    await t.bootApp(
      await fakeAppContainer(server: server),
      size: const Size(390, 1400),
    );
    expect(find.byType(BudgetHomePage), findsOneWidget);
  }

  Future<void> tap(WidgetTester t, Finder target) async {
    await t.tap(target);
    await t.settle();
  }

  Future<void> openSetting(WidgetTester t) async {
    await bootHome(t);
    await tap(t, find.byType(MascotDongle).first); // 머리글의 마스코트
    expect(find.byType(SettingPage), findsOneWidget);
  }

  /// 거래 입력 화면이 [amount]의 [title] 화면인지. 새 입력이면 금액은 0이고 지울 것이 없다.
  void expectEditing(String title, String amount, {required bool saved}) {
    final page = find.byType(TransactionEditPage);
    Finder inPage(Finder f) => find.descendant(of: page, matching: f);
    expect(inPage(find.text(title)), findsOneWidget);
    expect(inPage(find.text(amount)), findsOneWidget);
    expect(
      inPage(find.byKey(const Key('delete-button'))),
      saved ? findsOneWidget : findsNothing,
    );
  }

  testWidgets('＋는 새 지출 입력을 연다', (t) async {
    await bootHome(t);
    await tap(t, find.byIcon(Icons.add));
    expectEditing('지출 입력', '₩0', saved: false);
  });

  for (final (memo, amount) in [('택시', '₩4,321'), ('점심', '₩9,876')]) {
    testWidgets('홈의 최근 내역에서 $memo를 누르면 그 거래의 수정이다', (t) async {
      await bootHome(t);
      await tap(t, find.text(memo));
      expectEditing('지출 수정', amount, saved: true);
    });

    testWidgets('내역 탭에서 $memo를 누르면 그 거래의 수정이다', (t) async {
      await bootHome(t);
      await tap(t, find.text('내역'));
      await tap(
        t,
        find.descendant(
          of: find.byType(TransactionListPage),
          matching: find.text(memo),
        ),
      );
      expectEditing('지출 수정', amount, saved: true);
    });
  }

  testWidgets('홈의 순위 카드는 비교 탭으로 간다', (t) async {
    await bootHome(t);
    await tap(t, find.text('자세히 ›'));
    expect(find.byType(ComparePage), findsOneWidget);
    expect(find.byType(BudgetBottomNav), findsOneWidget); // 탭이지 덮은 화면이 아니다
  });

  testWidgets('홈의 분류 카드는 카테고리 분석을, 그 관리 링크는 편집 상태의 카테고리 관리를 연다', (t) async {
    await bootHome(t);
    await tap(t, find.byType(TopCategoryCard));
    expect(find.byType(CategoryAnalysisPage), findsOneWidget);

    await tap(t, find.byKey(const Key('category-manage-link')));
    expect(find.byType(CategoryManagePage), findsOneWidget);
    expect(find.text('카테고리 편집'), findsOneWidget);
  });

  testWidgets('설정의 카테고리 관리는 편집 상태가 아니다', (t) async {
    await openSetting(t);
    await tap(t, find.byKey(const Key('category-manage-tile')));
    expect(find.byType(CategoryManagePage), findsOneWidget);
    expect(find.text('카테고리 편집'), findsNothing);
  });

  testWidgets('설정의 프로필 카드는 프로필 수정을 연다', (t) async {
    await openSetting(t);
    await tap(t, find.byType(ProfileCard));
    expect(find.byType(ProfileEditPage), findsOneWidget);
  });

  testWidgets('설정의 회원 탈퇴는 회원 탈퇴 안내를 연다', (t) async {
    await openSetting(t);
    await tap(t, find.text('회원 탈퇴'));
    expect(find.byType(AccountDeletePage), findsOneWidget);
  });

  testWidgets('설정의 이용약관 · 개인정보는 이용약관 탭을 열고, 닫으면 설정이다', (t) async {
    await openSetting(t);
    await tap(t, find.text('이용약관 · 개인정보'));
    expect(
      t.widget<LegalPage>(find.byType(LegalPage)).initialTab,
      LegalTab.terms,
    );
    expect(find.text('세대 가계부 이용약관'), findsOneWidget);

    await tap(t, find.byType(RoundIconButton).last);
    expect(find.byType(LegalPage), findsNothing);
    expect(find.byType(SettingPage), findsOneWidget);
  });
}
