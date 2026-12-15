import 'package:alalay/services/database/app_database.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();
  final store = DatabaseKeyStore(storage);
  var deleted = 0;
  Future<void> deleteDatabase() async => deleted++;

  setUp(() => deleted = 0);

  test('a fresh install clears what an earlier install left behind (the iOS '
      'Keychain survives uninstalling), then makes a new key', () async {
    FlutterSecureStorage.setMockInitialValues({
      'alalay_db_key_v1': 'old-key',
      'alalai_lock_pin_v1': 'v2:aa:bb',
    });
    final key = await store.keyFor(
      databaseExists: false,
      deleteDatabase: deleteDatabase,
    );
    expect(key, isNot('old-key'));
    expect(key, hasLength(64));
    expect(await storage.read(key: 'alalai_lock_pin_v1'), isNull);
    expect(deleted, 0);
  });

  test('an existing database keeps its key and the PIN', () async {
    FlutterSecureStorage.setMockInitialValues({
      'alalay_db_key_v1': 'kept-key',
      'alalai_lock_pin_v1': 'v2:aa:bb',
    });
    final key = await store.keyFor(
      databaseExists: true,
      deleteDatabase: deleteDatabase,
    );
    expect(key, 'kept-key');
    expect(await storage.read(key: 'alalai_lock_pin_v1'), 'v2:aa:bb');
    expect(deleted, 0);
  });

  test(
    'a database without its key is replaced (it can never be read)',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final key = await store.keyFor(
        databaseExists: true,
        deleteDatabase: deleteDatabase,
      );
      expect(deleted, 1);
      expect(await storage.read(key: 'alalay_db_key_v1'), key);
    },
  );
}
