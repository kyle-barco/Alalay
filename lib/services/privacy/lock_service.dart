import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../../utils/logger.dart';

/// Fingerprint or PIN lock for the Library and Pamilya on shared phones.
///
/// Home, Lai, Features and reminders are never locked, so a forgotten PIN
/// never blocks a reminder. The PIN lives in the Android Keystore through
/// flutter_secure_storage, never in the database.
///
/// Concrete class; tests subclass it.
class LockService {
  LockService({this._auth, FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String _pinKey = 'alalai_lock_pin_v1';
  static final RegExp pinPattern = RegExp(r'^\d{4}$');

  final LocalAuthentication? _auth;
  final FlutterSecureStorage _storage;

  LocalAuthentication get _local => _auth ?? LocalAuthentication();

  /// True when the phone has a fingerprint (or face) unlock set up.
  Future<bool> canUseFingerprint() async {
    try {
      final supported = await _local.isDeviceSupported();
      if (!supported) return false;
      return await _local.canCheckBiometrics;
    } catch (e) {
      AppLogger.warn('Biometric check failed: $e');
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
      AppLogger.warn('Fingerprint failed: $e');
      return false;
    }
  }

  Future<void> setPin(String pin) async {
    if (!pinPattern.hasMatch(pin)) throw ArgumentError('PIN must be 4 digits');
    await _storage.write(key: _pinKey, value: pin);
  }

  Future<bool> hasPin() async => (await _storage.read(key: _pinKey)) != null;

  Future<bool> checkPin(String pin) async {
    final saved = await _storage.read(key: _pinKey);
    return saved != null && saved == pin;
  }

  Future<void> clearPin() => _storage.delete(key: _pinKey);
}
