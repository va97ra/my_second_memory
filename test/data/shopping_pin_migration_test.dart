import 'package:drift/native.dart';
import 'package:ez_data/ez_data.dart';
import 'package:ez_data/ez_data_io.dart';
import 'package:ez_domain/ez_domain.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_storage_test_support.dart';

void main() {
  test('PIN on and off keeps shopping lists and accounts', () async {
    SharedPreferences.setMockInitialValues({});
    final database = AppDatabase(NativeDatabase.memory());
    final storage = TestLocalStorage(database);
    addTearDown(storage.close);
    final date = DateTime(2026, 11, 20, 9);
    final list = ShoppingList(
      id: 'list-1',
      title: 'Продукты',
      plannedOn: date,
      startMinutes: 9 * 60,
      endMinutes: 11 * 60,
      items: [
        ShoppingItem(
          id: 'milk',
          name: 'Молоко 3,2%',
          quantity: '2',
          price: '178',
          bought: true,
          createdAt: date,
        ),
      ],
      createdAt: date,
      updatedAt: date,
    );
    await const LocalShoppingListRepository().saveLists([list]);
    await const LocalAccountRepository().saveAccounts([
      AccountItem(
        id: 'account-1',
        serviceName: 'Почта',
        login: 'me',
        password: 'secret',
        createdAt: date,
        updatedAt: date,
      ),
    ]);
    final cipher = await AppCipher.fromPin(
      pin: '1234',
      salt: List<int>.filled(16, 7),
    );
    addTearDown(cipher.destroy);
    final service = SecurityDataMigrationService(storage);

    await service.encryptPlainData(
      cipher: cipher,
      snapshot: const SecurityDataMigrationSnapshot(),
    );

    expect(await const LocalShoppingListRepository().loadLists(), isEmpty);
    expect(await const LocalAccountRepository().loadAccounts(), isEmpty);
    final underPin = EncryptedShoppingListRepository(
      store: EncryptedJsonStore(cipher: cipher),
      backend: storage.secureEntityBackend,
    );
    expect((await underPin.loadLists()).single.items.single.price, '178');

    await service.decryptToPlainData(cipher);

    final restored = await const LocalShoppingListRepository().loadLists();
    expect(restored.single.toJson(), list.toJson());
    expect(
      (await const LocalAccountRepository().loadAccounts()).single.serviceName,
      'Почта',
    );
    expect(
      await storage.secureEntityBackend.loadSecureEntities(
        EncryptedShoppingListRepository.entityKind,
      ),
      isEmpty,
    );
  });
}
