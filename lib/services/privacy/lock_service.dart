import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../../utils/logger.dart';
import '../clock.dart';
import '../secure_storage.dart';

/// Fingerprint or PIN lock for the Library and Pamilya on shared phones.
///
/// Home, Lai, Features and reminders are never locked, so a forgotten PIN
/// never blocks a reminder. The PIN lives in the Android Keystore (iOS:
/// Keychain, this phone only) through flutter_secure_storage (as a salted
/// PBKDF2-HMAC-SHA256 hash), never in the database.
///
/// Concrete class; tests subclass it.
class LockService {
  LockService({
    this._auth,
    FlutterSecureStorage? storage,
    this.clock = const SystemClock(),
  }) : _storage = storage ?? alalaySecureStorage;

  static const String _pinKey = 'alalai_lock_pin_v1';
  static const String _failuresKey = 'alalai_pin_failures_v1';
  static const String _lockoutUntilKey = 'alalai_pin_lockout_until_v1';
  static const String _v2Prefix = 'v2:';
  static const int _pbkdf2Iterations = 10000;
  static const int _saltBytes = 16;
  static const int _hashBytes = 32;

  /// Number of consecutive failed PIN guesses before a cooldown starts.
  static const int maxFailedAttempts = 5;

  /// Base cooldown duration after [maxFailedAttempts] wrong guesses.
  static const Duration baseCooldown = Duration(seconds: 30);

  /// Maximum cooldown duration for repeated lockouts.
  static const Duration maxCooldown = Duration(seconds: 300);

  static final RegExp pinPattern = RegExp(r'^\d{4}$');

  final LocalAuthentication? _auth;
  final FlutterSecureStorage _storage;
  final Clock clock;

  LocalAuthentication get _local => _auth ?? LocalAuthentication();

  /// True when the phone has a fingerprint (or face) unlock set up.
  Future<bool> canUseFingerprint() async {
    try {
      final supported = await _local.isDeviceSupported();
      if (!supported) return false;
      return await _local.canCheckBiometrics;
    } catch (e) {
      AppLogger.warn('Biometric check failed (${e.runtimeType})');
      return false;
    }
  }

  /// Shows the phone's own fingerprint prompt.
  Future<bool> authenticate(String reason) async {
    try {
      return await _local.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (e) {
      AppLogger.warn('Fingerprint failed (${e.runtimeType})');
      return false;
    }
  }

  Future<void> setPin(String pin) async {
    if (!pinPattern.hasMatch(pin)) throw ArgumentError('PIN must be 4 digits');
    final salt = _randomSalt();
    final hash = _pbkdf2(pin, salt);
    final encoded = '$_v2Prefix${_toHex(salt)}:${_toHex(hash)}';
    await _storage.write(key: _pinKey, value: encoded);
    await _resetFailures();
  }

  Future<bool> hasPin() async => (await _storage.read(key: _pinKey)) != null;

  /// Remaining cooldown time before another PIN guess is accepted.
  Future<Duration> remainingLockout() async {
    final raw = await _storage.read(key: _lockoutUntilKey);
    if (raw == null) return Duration.zero;
    final untilMs = int.tryParse(raw);
    if (untilMs == null) return Duration.zero;
    final diffMs = untilMs - clock.now().millisecondsSinceEpoch;
    return diffMs > 0 ? Duration(milliseconds: diffMs) : Duration.zero;
  }

  Future<bool> isLockedOut() async =>
      (await remainingLockout()) > Duration.zero;

  /// False for a wrong PIN, during a cooldown, and when secure storage cannot
  /// be read: the lock stays closed.
  Future<bool> checkPin(String pin) async {
    try {
      return await _checkPin(pin);
    } catch (e) {
      AppLogger.warn('PIN check failed (${e.runtimeType})');
      return false;
    }
  }

  Future<bool> _checkPin(String pin) async {
    if (await isLockedOut()) return false;
    final saved = await _storage.read(key: _pinKey);
    if (saved == null) return false;

    final matches = _verifyStoredPin(saved, pin);
    if (matches) {
      await _resetFailures();
      // Transparently migrate legacy plaintext 4-digit PINs to salted hash.
      if (!saved.startsWith(_v2Prefix)) {
        await setPin(pin);
      }
      return true;
    }

    await _recordFailure();
    return false;
  }

  /// Never throws: callers turn the lock off in settings too, and a PIN left
  /// behind is unused until [setPin] replaces it.
  Future<void> clearPin() async {
    try {
      await _storage.delete(key: _pinKey);
      await _resetFailures();
    } catch (e) {
      AppLogger.warn('PIN not cleared (${e.runtimeType})');
    }
  }

  Future<void> _resetFailures() async {
    await _storage.delete(key: _failuresKey);
    await _storage.delete(key: _lockoutUntilKey);
  }

  Future<void> _recordFailure() async {
    final prev =
        int.tryParse(await _storage.read(key: _failuresKey) ?? '') ?? 0;
    final failures = prev + 1;
    await _storage.write(key: _failuresKey, value: '$failures');
    if (failures >= maxFailedAttempts && failures % maxFailedAttempts == 0) {
      final tier = (failures ~/ maxFailedAttempts) - 1;
      final multiplier = 1 << tier.clamp(0, 4);
      final rawSeconds = baseCooldown.inSeconds * multiplier;
      final seconds = rawSeconds.clamp(
        baseCooldown.inSeconds,
        maxCooldown.inSeconds,
      );
      final until = clock.now().add(Duration(seconds: seconds));
      await _storage.write(
        key: _lockoutUntilKey,
        value: '${until.millisecondsSinceEpoch}',
      );
    }
  }

  static bool _verifyStoredPin(String saved, String candidate) {
    if (!saved.startsWith(_v2Prefix)) {
      return _constantTimeEquals(utf8.encode(saved), utf8.encode(candidate));
    }
    final parts = saved.substring(_v2Prefix.length).split(':');
    if (parts.length != 2) return false;
    final salt = _fromHex(parts[0]);
    final expected = _fromHex(parts[1]);
    if (salt == null || expected == null || expected.isEmpty) return false;
    final actual = _pbkdf2(candidate, salt);
    return _constantTimeEquals(actual, expected);
  }

  static List<int> _randomSalt() {
    final rng = Random.secure();
    return List<int>.generate(_saltBytes, (_) => rng.nextInt(256));
  }

  /// PBKDF2-HMAC-SHA256 (RFC 2898) using `package:crypto`.
  static List<int> _pbkdf2(String pin, List<int> salt) {
    final hmac = Hmac(sha256, utf8.encode(pin));
    final blockCount = (_hashBytes / 32).ceil();
    final output = <int>[];
    for (var block = 1; block <= blockCount; block++) {
      final blockBytes = [
        ...salt,
        (block >> 24) & 0xff,
        (block >> 16) & 0xff,
        (block >> 8) & 0xff,
        block & 0xff,
      ];
      var u = hmac.convert(blockBytes).bytes;
      final t = List<int>.from(u);
      for (var i = 1; i < _pbkdf2Iterations; i++) {
        u = hmac.convert(u).bytes;
        for (var j = 0; j < t.length; j++) {
          t[j] ^= u[j];
        }
      }
      output.addAll(t);
    }
    return output.sublist(0, _hashBytes);
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }

  static String _toHex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

  static List<int>? _fromHex(String hex) {
    if (hex.length.isOdd) return null;
    final out = <int>[];
    for (var i = 0; i < hex.length; i += 2) {
      final byte = int.tryParse(hex.substring(i, i + 2), radix: 16);
      if (byte == null) return null;
      out.add(byte);
    }
    return out;
  }
}
