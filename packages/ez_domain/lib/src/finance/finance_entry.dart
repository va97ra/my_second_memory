import 'money_amount.dart';

enum FinanceEntryKind { income, expense }

class FinanceEntry {
  FinanceEntry({
    required String id,
    required this.kind,
    required String amount,
    required String currencyCode,
    required String category,
    required this.occurredOn,
    required this.createdAt,
    required this.updatedAt,
    String description = '',
    this.budgetId,
  })  : id = id.trim(),
        amount = normalizedMoneyAmount(amount),
        currencyCode = currencyCode.trim().toUpperCase(),
        category = category.trim(),
        description = description.trim() {
    if (this.id.isEmpty) {
      throw const FormatException('Finance entry id must not be empty');
    }
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(this.currencyCode)) {
      throw const FormatException('Finance currency must be an ISO code');
    }
    if (this.category.isEmpty) {
      throw const FormatException('Finance category must not be empty');
    }
  }

  final String id;
  final FinanceEntryKind kind;

  /// Canonical positive decimal representation. Never stored as a double.
  final String amount;
  final String currencyCode;
  final String category;
  final String description;
  final DateTime occurredOn;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Лимит, в счёт которого идёт операция; `null` — ни в какой.
  ///
  /// Лимита с таким идентификатором может уже не быть: удаление лимита
  /// операций не переписывает, и ссылка просто никуда не ведёт.
  final String? budgetId;

  FinanceEntry copyWith({
    FinanceEntryKind? kind,
    String? amount,
    String? currencyCode,
    String? category,
    String? description,
    DateTime? occurredOn,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return FinanceEntry(
      id: id,
      kind: kind ?? this.kind,
      amount: amount ?? this.amount,
      currencyCode: currencyCode ?? this.currencyCode,
      category: category ?? this.category,
      description: description ?? this.description,
      occurredOn: occurredOn ?? this.occurredOn,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      budgetId: budgetId,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'kind': kind.name,
        'amount': amount,
        'currencyCode': currencyCode,
        'category': category,
        'description': description,
        'occurredOn': occurredOn.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        // Без лимита ключа нет: операции прошлых версий пишутся точно так же,
        // как раньше, и синхронизация не считает их изменёнными.
        if (budgetId != null) 'budgetId': budgetId,
      };

  factory FinanceEntry.fromJson(Map<String, Object?> json) {
    return FinanceEntry(
      id: json['id'] as String,
      kind: FinanceEntryKind.values.byName(json['kind'] as String),
      amount: json['amount'] as String,
      currencyCode: json['currencyCode'] as String,
      category: json['category'] as String,
      description: json['description'] as String? ?? '',
      occurredOn: DateTime.parse(json['occurredOn'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      budgetId: json['budgetId'] as String?,
    );
  }
}
