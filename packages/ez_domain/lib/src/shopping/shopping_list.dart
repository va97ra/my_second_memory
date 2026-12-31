import 'package:decimal/decimal.dart';

import '../finance/finance_receipt.dart';
import '../finance/money_amount.dart';
import 'shopping_input.dart';
import 'shopping_item.dart';

/// Закупка: список того, что купить, с днём и примерным временем.
///
/// Живёт отдельной сущностью, как аккаунт или график смен, а не записью
/// ленты (решение владельца 20 ноября 2026): создаётся только во вкладке
/// «Покупки», календарь показывает её на её дне и открывает по
/// идентификатору.
///
/// Строки лежат внутри закупки, новые — сверху. Подтверждённая закупка
/// держит расход в финансах под идентификатором [expenseId]: он выводится
/// из идентификатора закупки, поэтому связь не хранится вторым полем и не
/// может разойтись.
///
/// К закупке можно приложить кассовый чек ([receipt]): тогда потрачено
/// столько, сколько в чеке, а не сколько набралось по ценам строк.
class ShoppingList {
  ShoppingList({
    required String id,
    String title = '',
    DateTime? plannedOn,
    this.startMinutes,
    this.endMinutes,
    this.items = const [],
    this.currencyCode,
    this.confirmedAt,
    this.receipt,
    required this.createdAt,
    required this.updatedAt,
  })  : id = id.trim(),
        title = title.trim(),
        plannedOn = plannedOn == null
            ? null
            : DateTime(plannedOn.year, plannedOn.month, plannedOn.day) {
    if (this.id.isEmpty) {
      throw const FormatException('Shopping list id must not be empty');
    }
    if (endMinutes != null && startMinutes == null) {
      throw const FormatException('Shopping end time needs a start time');
    }
  }

  final String id;

  /// Название, которое дал человек. Может быть пустым.
  final String title;

  /// День закупки без времени; `null` — когда-нибудь, в календаре её нет.
  final DateTime? plannedOn;

  /// Начало и конец от полуночи дня начала, включая часы после полуночи.
  final int? startMinutes;
  final int? endMinutes;
  final List<ShoppingItem> items;

  /// Валюта цен. Запоминается при подтверждении: это валюта расхода.
  final String? currencyCode;
  final DateTime? confirmedAt;

  /// Приложенный кассовый чек или `null`.
  final ShoppingReceipt? receipt;
  final DateTime createdAt;
  final DateTime updatedAt;

  static String expenseIdFor(String listId) => 'shopping_$listId';

  /// Идентификатор расхода в финансах, который заводит подтверждение.
  String get expenseId => expenseIdFor(id);

  bool get isConfirmed => confirmedAt != null;

  List<ShoppingItem> get boughtItems => [
        for (final item in items)
          if (item.bought) item,
      ];

  /// Сумма купленных строк с ценой.
  Decimal get total {
    var sum = Decimal.zero;
    for (final item in boughtItems) {
      sum += item.total ?? Decimal.zero;
    }
    return sum;
  }

  /// Сколько потрачено: по чеку, если он приложен, иначе [total].
  Decimal get spent {
    final receipt = this.receipt;
    return receipt == null ? total : Decimal.parse(receipt.amount);
  }

  /// Валюта [spent]: у чека всегда рубли, иначе запомненная подтверждением.
  String? get spentCurrencyCode =>
      receipt == null ? currencyCode : FinanceReceipt.currencyCode;

  ShoppingList copyWith({
    String? title,
    DateTime? plannedOn,
    bool clearPlannedOn = false,
    int? startMinutes,
    int? endMinutes,
    bool clearTime = false,
    List<ShoppingItem>? items,
    String? currencyCode,
    DateTime? confirmedAt,
    bool clearConfirmation = false,
    ShoppingReceipt? receipt,
    bool clearReceipt = false,
    DateTime? updatedAt,
  }) {
    return ShoppingList(
      id: id,
      title: title ?? this.title,
      plannedOn: clearPlannedOn ? null : plannedOn ?? this.plannedOn,
      startMinutes: clearTime ? null : startMinutes ?? this.startMinutes,
      endMinutes: clearTime ? null : endMinutes ?? this.endMinutes,
      items: items ?? this.items,
      currencyCode:
          clearConfirmation ? null : currencyCode ?? this.currencyCode,
      confirmedAt: clearConfirmation ? null : confirmedAt ?? this.confirmedAt,
      receipt: clearReceipt ? null : receipt ?? this.receipt,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Положенное встаёт сверху. Товар, который уже ждёт в списке, второй
  /// строкой не повторяется: количество складывается. К купленному и к строке
  /// с суммой по чеку ничего не прибавляют — их цена уже посчитана.
  ShoppingList withItemsAdded(List<ShoppingItem> added) {
    final rest = [...items];
    final top = <ShoppingItem>[];
    for (final item in added) {
      final key = shoppingNameKey(item.name);
      final at = rest.indexWhere((waiting) =>
          !waiting.bought &&
          waiting.price == null &&
          shoppingNameKey(waiting.name) == key &&
          shoppingQuantitySum(waiting.quantity, item.quantity) != null);
      if (at < 0) {
        top.add(item);
        continue;
      }
      final waiting = rest.removeAt(at);
      top.add(waiting.copyWith(
        quantity: shoppingQuantitySum(waiting.quantity, item.quantity),
      ));
    }
    return copyWith(items: [...top.reversed, ...rest]);
  }

  ShoppingList withItem(ShoppingItem item) => copyWith(items: [
        for (final existing in items)
          if (existing.id == item.id) item else existing,
      ]);

  ShoppingList withoutItem(String itemId) => copyWith(items: [
        for (final existing in items)
          if (existing.id != itemId) existing,
      ]);

  Map<String, Object?> toJson() => {
        'id': id,
        'title': title,
        'plannedOn': plannedOn == null ? null : _dateKey(plannedOn!),
        'startMinutes': startMinutes,
        'endMinutes': endMinutes,
        'items': [for (final item in items) item.toJson()],
        'currencyCode': currencyCode,
        'confirmedAt': confirmedAt?.toUtc().toIso8601String(),
        if (receipt case final receipt?) 'receipt': receipt.toJson(),
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory ShoppingList.fromJson(Map<String, Object?> json) {
    final plannedOn = json['plannedOn'] as String?;
    final confirmedAt = json['confirmedAt'] as String?;
    final receipt = json['receipt'] as Map?;
    return ShoppingList(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      plannedOn: plannedOn == null ? null : DateTime.parse(plannedOn),
      startMinutes: json['startMinutes'] as int?,
      endMinutes: json['endMinutes'] as int?,
      items: [
        for (final raw in json['items'] as List<dynamic>? ?? const [])
          ShoppingItem.fromJson(Map<String, Object?>.from(raw as Map)),
      ],
      currencyCode: json['currencyCode'] as String?,
      confirmedAt:
          confirmedAt == null ? null : DateTime.parse(confirmedAt).toLocal(),
      receipt: receipt == null
          ? null
          : ShoppingReceipt.fromJson(Map<String, Object?>.from(receipt)),
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
    );
  }
}

/// Кассовый чек, приложенный к закупке.
class ShoppingReceipt {
  ShoppingReceipt({
    required String id,
    required String amount,
    required DateTime occurredOn,
  })  : id = id.trim(),
        amount = normalizedMoneyAmount(amount),
        occurredOn =
            DateTime(occurredOn.year, occurredOn.month, occurredOn.day) {
    if (this.id.isEmpty) {
      throw const FormatException('Shopping receipt id must not be empty');
    }
  }

  /// Тот же идентификатор, под которым чек лёг бы в финансы отдельным
  /// расходом. По нему один чек узнаётся в закупке и в финансах.
  final String id;

  /// Сумма чека в рублях строкой без хвостовых нулей.
  final String amount;

  /// День покупки по чеку.
  final DateTime occurredOn;

  Map<String, Object?> toJson() => {
        'id': id,
        'amount': amount,
        'occurredOn': _dateKey(occurredOn),
      };

  factory ShoppingReceipt.fromJson(Map<String, Object?> json) =>
      ShoppingReceipt(
        id: json['id'] as String,
        amount: json['amount'] as String,
        occurredOn: DateTime.parse(json['occurredOn'] as String),
      );
}

/// День без времени и без часового пояса: `2026-11-20`. Так день закупки не
/// уезжает на соседний, когда её открывают в другом поясе.
String _dateKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
