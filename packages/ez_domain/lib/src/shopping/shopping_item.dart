import '../finance/money_amount.dart';

/// Одна строка закупки: что купить, сколько и за сколько купил.
///
/// Цена пустая, пока товар не куплен: её вписывают в магазине или дома по
/// чеку. Количество — то, что человек написал («2», «10 шт», «1,5 кг»), а не
/// число: считать с ним нечего, его только читают.
class ShoppingItem {
  ShoppingItem({
    required String id,
    required String name,
    String quantity = '',
    String? price,
    this.bought = false,
    this.section,
    required this.createdAt,
  })  : id = id.trim(),
        name = name.trim(),
        quantity = quantity.trim(),
        price = price == null ? null : normalizedMoneyAmount(price) {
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

  /// Цена строкой без хвостовых нулей ([normalizedMoneyAmount]) или `null`.
  final String? price;
  final bool bought;

  /// Раздел заготовок, к которому товар отнесли: «dairy», «bread»… По нему
  /// своё, вписанное руками, встаёт в нужный раздел в следующий раз. `null` —
  /// раздел не выбран.
  final String? section;
  final DateTime createdAt;

  ShoppingItem copyWith({
    String? name,
    String? quantity,
    String? price,
    bool clearPrice = false,
    bool? bought,
  }) {
    return ShoppingItem(
      id: id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      price: clearPrice ? null : price ?? this.price,
      bought: bought ?? this.bought,
      section: section,
      createdAt: createdAt,
    );
  }

  Map<String, Object?> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'price': price,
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
      bought: json['bought'] as bool? ?? false,
      section: json['section'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String).toLocal(),
    );
  }
}
