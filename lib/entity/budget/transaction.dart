import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:sedae_budget/entity/budget/budget_category.dart';
import 'package:sedae_budget/entity/budget/transaction_type.dart';
import 'package:uuid/uuid.dart';

part 'transaction.freezed.dart';

@freezed
abstract class Transaction with _$Transaction {
  const factory Transaction({
    required String id,
    required int amount, // 원 단위 정수
    /// 적어 둔 기본 분류. 사용자 카테고리면 그 상위 분류. 거래의 카테고리 판정은 `CategoryCatalog`로 한다.
    /// 수입은 카테고리가 없다(서버에서 읽은 값을 그대로 두고 앱은 쓰지 않는다).
    required BudgetCategory base,
    required DateTime date,
    required TransactionType type,
    String? memo,

    /// 사용자가 만든 카테고리(CustomCategory) id. null이면 기본 분류 그대로.
    String? customCategoryId,
  }) = _Transaction;

  /// 새 거래. id는 클라이언트 UUID다([id]를 주지 않으면 새로 만든다).
  factory Transaction.create({
    String? id,
    required int amount,
    required BudgetCategory base,
    required DateTime date,
    required TransactionType type,
    String? memo,
    String? customCategoryId,
  }) => Transaction(
    id: id ?? const Uuid().v4(),
    amount: amount,
    base: base,
    date: date,
    type: type,
    memo: memo,
    customCategoryId: customCategoryId,
  );
}
