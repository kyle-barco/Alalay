import 'package:alalay/services/privacy/lock_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LockService lock;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    lock = LockService();
  });

  group('LockService PIN', () {
    test('has no PIN until one is set', () async {
      expect(await lock.hasPin(), isFalse);
      expect(await lock.checkPin('1234'), isFalse);
    });

    test('accepts exactly four digits', () async {
      await lock.setPin('0420');
      expect(await lock.hasPin(), isTrue);
      expect(await lock.checkPin('0420'), isTrue);
      expect(await lock.checkPin('0421'), isFalse);
    });

    for (final bad in ['123', '12345', 'abcd', '12 4', '']) {
      test('rejects "$bad" and stores nothing', () async {
        await expectLater(lock.setPin(bad), throwsArgumentError);
        expect(await lock.hasPin(), isFalse);
      });
    }

    test('a rejected PIN does not replace the saved one', () async {
      await lock.setPin('1111');
      await expectLater(lock.setPin('99'), throwsArgumentError);
      expect(await lock.checkPin('1111'), isTrue);
    });

    test('clearPin removes it', () async {
      await lock.setPin('1111');
      await lock.clearPin();
      expect(await lock.hasPin(), isFalse);
      expect(await lock.checkPin('1111'), isFalse);
    });
  });
}
