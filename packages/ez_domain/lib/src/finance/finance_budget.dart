import 'money_amount.dart';

/// Лимит: сумма, выделенная на что-то одно, — поездку, ремонт, подарки.
///
/// Лимит — не доход. Деньги, из которых он выделен, уже записаны в журнале,
/// и вторая запись о них завысила бы баланс. Какие операции идут в счёт
/// лимита, помнят сами операции (`FinanceEntry.budgetId`), поэтому поездка
/// через границу месяца ничего не теряет.
class FinanceBudget {
  FinanceBudget({
    required String id,
    required String name,
    required String amount,
    required String currencyCode,
    required this.createdAt,
    required this.updatedAt,
  })  : id = id.trim(),
        name = name.trim(),
        amount = normalizedMoneyAmount(amount),
        currencyCode = currencyCode.trim().toUpperCase() {
    if (this.id.isEmpty) {
      throw const FormatException('Finance budget id must not be empty');
    }
    if (this.name.isEmpty) {
      throw const FormatException('Finance budget name must not be empty');
    }
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(this.currencyCode)) {
      throw const FormatException('Finance budget currency must be ISO code');
    }
  }

  final String id;
  final String name;

  /// Выделенная сумма: та же запись числа, что у операции.
  final String amount;

  /// Валюта лимита. Операции других валют в счёт не идут: журналы валют
  /// независимы.
  final String currencyCode;
  final DateTime createdAt;
  final DateTime updatedAt;

  FinanceBudget copyWith({
    String? name,
    String? amount,
    DateTime? updatedAt,
  }) =>
      FinanceBudget(
        id: id,
        name: name ?? this.name,
        amount: amount ?? this.amount,
        currencyCode: currencyCode,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'amount': amount,
        'currencyCode': currencyCode,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory FinanceBudget.fromJson(Map<String, Object?> json) => FinanceBudget(
        id: json['id'] as String,
        name: json['name'] as String,
        amount: json['amount'] as String,
        currencyCode: json['currencyCode'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
        updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      );
}
