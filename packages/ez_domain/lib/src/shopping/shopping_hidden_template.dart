import 'shopping_catalog.dart';

/// Заготовка, которую человек убрал из разделов.
///
/// Заготовки сами нигде не лежат: стартовый набор — строки приложения, своё —
/// товары прошлых закупок. Поэтому удаление хранится отметкой «не показывать»
/// с ключом названия, и отметка ездит на все устройства. Вписал то же
/// название руками снова — отметка снимается.
class ShoppingHiddenTemplate {
  ShoppingHiddenTemplate({
    required String name,
    required this.updatedAt,
  })  : name = name.trim(),
        id = shoppingNameKey(name) {
    if (id.isEmpty) {
      throw const FormatException('Hidden template name must not be empty');
    }
  }

  /// Ключ названия ([shoppingNameKey]): одно и то же название, набранное с
  /// другой буквы, — та же заготовка.
  final String id;
  final String name;
  final DateTime updatedAt;

  ShoppingHiddenTemplate copyWith({DateTime? updatedAt}) =>
      ShoppingHiddenTemplate(
        name: name,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  Map<String, Object?> toJson() => {
        'name': name,
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory ShoppingHiddenTemplate.fromJson(Map<String, Object?> json) =>
      ShoppingHiddenTemplate(
        name: json['name'] as String,
        updatedAt: DateTime.parse(json['updatedAt'] as String).toLocal(),
      );
}
