import 'package:alalay/services/clock.dart';
import 'package:alalay/services/privacy/lock_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _MutableClock implements Clock {
  _MutableClock(this._now);

  DateTime _now;

  @override
  DateTime now() => _now;

  void advance(Duration delta) => _now = _now.add(delta);
}

/// A Keystore that fails on every read and delete.
class _BrokenStorage extends FlutterSecureStorage {
  const _BrokenStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) => throw PlatformException(code: 'KeystoreError');

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) => throw PlatformException(code: 'KeystoreError');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MutableClock clock;
  late LockService lock;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    clock = _MutableClock(DateTime(2026, 12, 8, 12, 0));
    lock = LockService(clock: clock);
  });

  group('LockService PIN', () {
    test('stays locked, without throwing, when the Keystore fails', () async {
      final broken = LockService(storage: const _BrokenStorage(), clock: clock);
      expect(await broken.checkPin('0420'), isFalse);
      await broken.clearPin();
    });

    test('has no PIN until one is set', () async {
      expect(await lock.hasPin(), isFalse);
      expect(await lock.checkPin('1234'), isFalse);
    });

    test(
      'accepts exactly four digits and stores salted hash (not plaintext)',
      () async {
        await lock.setPin('0420');
        expect(await lock.hasPin(), isTrue);
        expect(await lock.checkPin('0420'), isTrue);
        expect(await lock.checkPin('0421'), isFalse);

        const storage = FlutterSecureStorage();
        final raw = await storage.read(key: 'alalai_lock_pin_v1');
        expect(raw, isNotNull);
        expect(raw, startsWith('v2:'));
        expect(raw, isNot(contains('0420')));
      },
    );

    test('migrates legacy plaintext 4-digit PIN on successful check', () async {
      FlutterSecureStorage.setMockInitialValues({'alalai_lock_pin_v1': '0420'});
      expect(await lock.checkPin('0420'), isTrue);

      const storage = FlutterSecureStorage();
      final raw = await storage.read(key: 'alalai_lock_pin_v1');
      expect(raw, startsWith('v2:'));
      expect(await lock.checkPin('0420'), isTrue);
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

    test('clearPin removes PIN and lockout state', () async {
      await lock.setPin('1111');
      for (var i = 0; i < LockService.maxFailedAttempts; i++) {
        await lock.checkPin('0000');
      }
      expect(await lock.isLockedOut(), isTrue);
      await lock.clearPin();
      expect(await lock.hasPin(), isFalse);
      expect(await lock.isLockedOut(), isFalse);
      expect(await lock.checkPin('1111'), isFalse);
    });

    test(
      'enforces cooldown after 5 failed attempts and persists across restarts',
      () async {
        await lock.setPin('0420');
        for (var i = 0; i < LockService.maxFailedAttempts - 1; i++) {
          expect(await lock.checkPin('9999'), isFalse);
          expect(await lock.isLockedOut(), isFalse);
        }
        // 5th failure triggers 30s lockout.
        expect(await lock.checkPin('9999'), isFalse);
        expect(await lock.isLockedOut(), isTrue);
        expect(await lock.remainingLockout(), LockService.baseCooldown);

        // Even a new LockService instance (simulating app restart) stays locked out
        // and rejects the correct PIN until cooldown expires.
        final restarted = LockService(clock: clock);
        expect(await restarted.isLockedOut(), isTrue);
        expect(await restarted.checkPin('0420'), isFalse);

        // Advance past cooldown -> correct PIN succeeds and resets failures.
        clock.advance(const Duration(seconds: 31));
        expect(await restarted.isLockedOut(), isFalse);
        expect(await restarted.checkPin('0420'), isTrue);
      },
    );
  });
}
