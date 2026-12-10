import 'package:decimal/decimal.dart';

import '../finance/money_amount.dart';
import 'shopping_input.dart';

/// Одна строка закупки: что купить, сколько и за сколько купил.
class ShoppingItem {
  ShoppingItem({
    required String id,
    required String name,
    String quantity = '',
    String? price,
    String? unitPrice,
    this.bought = false,
    this.section,
    required this.createdAt,
  })  : id = id.trim(),
        name = name.trim(),
        quantity = quantity.trim(),
        price = price == null || unitPrice != null
            ? null
            : normalizedMoneyAmount(price),
        unitPrice =
            unitPrice == null ? null : normalizedMoneyAmount(unitPrice) {
    if (this.id.isEmpty) {
      throw const FormatException('Shopping item id must not be empty');
    }
    if (this.name.isEmpty) {
      throw const FormatException('Shopping item name must not be empty');
    }
  }

  final String id;
  final String name;
  final String quantity;

  /// Сумма с чека у строки, сохранённой до ввода цены за единицу.
  final String? price;

  /// Цена за единицу строкой без хвостовых нулей ([normalizedMoneyAmount]).
  final String? unitPrice;
  final bool bought;

  /// Раздел заготовок, к которому товар отнесли: «dairy», «bread»… По нему
  /// своё, вписанное руками, встаёт в нужный раздел в следующий раз. `null` —
  /// раздел не выбран.
  final String? section;
  final DateTime createdAt;

  /// Сумма строки. Как и касса, округляет её до копейки половиной вверх:
  /// 1,333 кг по 99,99 — это 133,29, а не 133,28667.
  Decimal? get total {
    final unitPrice = this.unitPrice;
    if (unitPrice == null) {
      final legacyTotal = price;
      return legacyTotal == null ? null : Decimal.parse(legacyTotal);
    }
    final amount = shoppingQuantityAmount(quantity);
    if (amount == null) return null;
    return (amount * Decimal.parse(unitPrice)).round(scale: 2);
  }

  ShoppingItem copyWith({
    String? name,
    String? quantity,
    String? price,
    String? unitPrice,
    bool clearPrice = false,
    bool? bought,
  }) {
    return ShoppingItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      price: clearPrice ? null : price ?? this.price,
      unitPrice: clearPrice ? null : unitPrice ?? this.unitPrice,
      bought: bought ?? this.bought,
      section: section,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        // Старые версии читают price как сумму всей строки.
        'price': total?.toString(),
        if (unitPrice != null) 'unitPrice': unitPrice,
        'bought': bought,
        'section': section,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory ShoppingItem.fromJson(Map<String, Object?> json) {
    return ShoppingItem(
      id: json['id'] as String,
      name: json['name'] as String,
      quantity: json['quantity'] as String? ?? '',
      price: json['price'] as String?,
      unitPrice: json['unitPrice'] as String?,
      bought: json['bought'] as bool? ?? false,
      section: json['section'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }
}
