import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sedae_budget/entity/entity.dart';
import 'package:sedae_budget/presentation/page/budget/ledger.view_model.dart';
import 'package:sedae_budget/presentation/page/login/session_data.view_model.dart';
import 'package:sedae_budget/presentation/service/dependency_provider.dart';

/// 탈퇴하면 지워지는 거래(지출·수입)의 수. 건수만 주는 API가 없어, 앱이 거래를 적을 수 있는 기간
/// ([YearMonth.earliest]부터 이번 달까지)을 모두 읽어 센다. 탈퇴 화면을 열 때마다 다시 센다.
final accountRecordCountProvider = FutureProvider.autoDispose<int>((ref) {
  final transactions = ref.watch(transactionRepositoryProvider);
  final today = ref.read(selectedMonthProvider.notifier).today;
  return readSessionData(
    ref,
    signedOut: 0,
    read: () async => (await transactions.getRange(
      YearMonth.earliest.start,
      YearMonth.of(today).end,
    )).unwrap().length,
  );
});
