/// Как список однотипных вещей лежит на устройстве: под какими ключами и как
/// одна вещь превращается в JSON и обратно.
///
/// Аккаунты, графики смен и закупки хранятся одинаково — списком целиком,
/// открытым или зашифрованным. Описание формата у каждого своё, а чтение и
/// запись — одни на всех: [LocalEntityListStore] и
/// `EncryptedEntityListStore`. Пока у каждого вида был свой код, они
/// расходились в мелочах, и правка одного забывалась во втором.
class EntityListFormat<T> {
  const EntityListFormat({
    required this.plainKey,
    required this.encryptedKey,
    required this.entityKind,
    required this.idOf,
    required this.toJson,
    required this.fromJson,
  });

  /// Ключ открытого списка в SharedPreferences.
  final String plainKey;

  /// Ключ зашифрованного списка из версий до построчного хранилища.
  final String encryptedKey;

  /// Вид строк в построчном зашифрованном хранилище.
  final String entityKind;
  final String Function(T item) idOf;
  final Map<String, Object?> Function(T item) toJson;
  final T Function(Map<String, Object?> json) fromJson;

  List<T> decodeList(List<dynamic> raw) => [
        for (final entry in raw)
          fromJson(Map<String, Object?>.from(entry as Map)),
      ];

  List<Map<String, Object?>> encodeList(List<T> items) =>
      [for (final item in items) toJson(item)];
}
