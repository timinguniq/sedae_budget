import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/legal/legal_content.dart';
import 'package:sedae_budget/presentation/route/route_path.dart';

/// 화면을 여는 방법. 어느 경로에 무엇을 넘기는지는 여기와 그것을 받는 라우터(`custom_route.dart`)만 안다.
/// 화면은 go_router를 직접 부르지 않는다(`test/architecture`가 검사한다). 닫는 방법은 `close_screen.dart`.
extension OpenScreen on BuildContext {
  /// 홈 탭으로 간다. 실제 행선지(로그인·온보딩·연결 안 됨·홈)는 전역 가드(sessionRedirect)가 정한다.
  void goHome() => go(RoutePath.budgetHome.path);

  /// 비교 탭으로 간다.
  void goCompare() => go(RoutePath.compare.path);

  /// 새 거래 입력.
  void openNewTransaction() => push(RoutePath.transactionEdit.path);

  /// [transaction] 수정.
  void openTransaction(Transaction transaction) =>
      push(RoutePath.transactionEdit.path, extra: transaction);

  void openCategoryAnalysis() => push(RoutePath.categoryAnalysis.path);

  /// 카테고리 관리. [editing]이면 편집 상태로 연다.
  void openCategoryManage({bool editing = false}) =>
      push(RoutePath.categoryManage.path, extra: editing);

  void openSetting() => push(RoutePath.setting.path);

  void openProfileEdit() => push(RoutePath.profileEdit.path);

  void openAccountDelete() => push(RoutePath.accountDelete.path);

  /// 약관 및 정책을 [tab]으로 연다.
  void openLegal(LegalTab tab) => push(RoutePath.terms.path, extra: tab);
}
