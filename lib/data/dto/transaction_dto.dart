import 'package:json_annotation/json_annotation.dart';
import 'package:sedae_budget/data/dto/category_wire.dart';
import 'package:sedae_budget/entity/entity.dart';

part 'transaction_dto.g.dart';

/// `/v1/transactions` 응답 한 건. 일시는 서버가 UTC로 준다.
/// 서버가 정하는 `createdAt`·`updatedAt`은 앱이 쓰지 않아 읽지 않는다.
@JsonSerializable(createToJson: false)
class TransactionDto {
  const TransactionDto({
    required this.id,
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.type,
    this.memo,
    this.customCategoryId,
  });

  factory TransactionDto.fromJson(Map<String, dynamic> json) =>
      _$TransactionDtoFromJson(json);

  final String id;
  final int amount;
  final int categoryId;
  final DateTime date;
  final TransactionType type;
  final String? memo;
  final String? customCategoryId;

  /// 서버 응답(UTC) → 엔티티(로컬 시각). 모르는 분류 id(서버가 늘린 분류, 수입에 적힌 아무 값)는
  /// 기타로 읽는다 — 지출은 합계에서 빠지지 않고, 수입의 분류는 앱이 쓰지 않는다.
  Transaction toEntity() => Transaction(
    id: id,
    amount: amount,
    base: budgetCategoryFromWire(categoryId) ?? BudgetCategory.etc,
    date: date.toLocal(),
    type: type,
    memo: memo,
    customCategoryId: customCategoryId,
  );
}

/// PUT 바디. id는 경로로 보낸다.
@JsonSerializable(createFactory: false)
class TransactionBodyDto {
  const TransactionBodyDto({
    required this.amount,
    required this.categoryId,
    required this.date,
    required this.type,
    this.memo,
    this.customCategoryId,
  });

  /// 일시는 UTC로 보낸다.
  factory TransactionBodyDto.fromEntity(Transaction t) => TransactionBodyDto(
    amount: t.amount,
    categoryId: t.base.wire,
    date: t.date.toUtc(),
    type: t.type,
    memo: t.memo,
    customCategoryId: t.customCategoryId,
  );

  final int amount;
  final int categoryId;
  final DateTime date;
  final TransactionType type;
  final String? memo;
  final String? customCategoryId;

  Map<String, dynamic> toJson() => _$TransactionBodyDtoToJson(this);
}

/// 기간 조회 쿼리 값(UTC ISO-8601).
String utcQuery(DateTime local) => local.toUtc().toIso8601String();
