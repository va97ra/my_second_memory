import 'package:decimal/decimal.dart';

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

  /// Примерное начало и конец, в минутах от полуночи.
  final int? startMinutes;
  final int? endMinutes;
  final List<ShoppingItem> items;

  /// Валюта цен. Запоминается при подтверждении: это валюта расхода.
  final String? currencyCode;
  final DateTime? confirmedAt;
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

  /// Сколько потрачено: купленные строки с ценой.
  Decimal get total {
    var sum = Decimal.zero;
    for (final item in items) {
      final price = item.price;
      if (item.bought && price != null) sum += Decimal.parse(price);
    }
    return sum;
  }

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
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Новые строки встают сверху.
  ShoppingList withItemsAdded(List<ShoppingItem> added) =>
      copyWith(items: [...added.reversed, ...items]);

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
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory ShoppingList.fromJson(Map<String, Object?> json) {
    final plannedOn = json['plannedOn'] as String?;
    final confirmedAt = json['confirmedAt'] as String?;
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
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
      updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
    );
  }
}

/// День без времени и без часового пояса: `2026-11-20`. Так день закупки не
/// уезжает на соседний, когда её открывают в другом поясе.
String _dateKey(DateTime date) => '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
