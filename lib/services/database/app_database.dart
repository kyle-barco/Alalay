import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as cipher;
import 'package:sqflite_sqlcipher/sqlite_api.dart' show OpenDatabaseOptions;

import '../../utils/logger.dart';
import '../secure_storage.dart';
import 'schema.dart';

export 'package:sqflite_sqlcipher/sqlite_api.dart'
    show ConflictAlgorithm, Database, Transaction;

/// Creates and keeps the SQLCipher key in the Android Keystore (iOS:
/// Keychain, this phone only; see [alalaySecureStorage]).
///
/// The key is 32 random bytes (256 bits) from a secure random generator,
/// created on first launch. It is never hard-coded and never derived from
/// anything the senior must remember.
class DatabaseKeyStore {
  DatabaseKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? alalaySecureStorage;

  static const String _keyName = 'alalay_db_key_v1';

  final FlutterSecureStorage _storage;

  Future<String?> readKey() => _storage.read(key: _keyName);

  Future<String> createKey() async {
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final key = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    await _storage.write(key: _keyName, value: key);
    return key;
  }

  Future<void> deleteKey() => _storage.delete(key: _keyName);

  /// Clears everything in secure storage: the key and the PIN.
  Future<void> deleteAll() => _storage.deleteAll();

  /// The key for the database file, creating one when needed.
  ///
  /// - No database file yet (a fresh install): anything left in secure
  ///   storage is from an earlier install. The iOS Keychain survives
  ///   uninstalling, so an old PIN would lock the new Library; it is all
  ///   cleared first, as uninstalling does on Android.
  /// - A file but no key (app data partly cleared): the file can never be
  ///   decrypted, so [deleteDatabase] removes it and a new key is made.
  /// - The key cannot be read right now (Keystore error): throws, and nothing
  ///   is deleted.
  Future<String> keyFor({
    required bool databaseExists,
    required Future<void> Function() deleteDatabase,
  }) async {
    if (!databaseExists) {
      await deleteAll();
      return createKey();
    }
    final key = await readKey();
    if (key != null) return key;
    AppLogger.warn('Database key missing; recreating the database.');
    await deleteDatabase();
    return createKey();
  }
}

/// The single shared database. Open it once at startup and pass it to the
/// repositories; nothing else touches SQL.
class AppDatabase {
  AppDatabase(this.db);

  static const String fileName = 'alalay.db';

  final cipher.Database db;

  /// Opens (or creates) the encrypted database on the phone.
  static Future<AppDatabase> openEncrypted({DatabaseKeyStore? keyStore}) async {
    if (kIsWeb) {
      // shortcut: unencrypted browser SQLite for Chrome dev testing only, never ship web.
      final db = await databaseFactoryFfiWeb.openDatabase(
        fileName,
        options: OpenDatabaseOptions(
          version: Schema.version,
          onConfigure: Schema.onConfigure,
          onCreate: Schema.onCreate,
          onUpgrade: Schema.onUpgrade,
          onDowngrade: Schema.onDowngrade,
        ),
      );
      return AppDatabase(db);
    }
    final store = keyStore ?? DatabaseKeyStore();
    final path = p.join(await cipher.getDatabasesPath(), fileName);

    final key = await store.keyFor(
      databaseExists: await File(path).exists(),
      deleteDatabase: () => cipher.deleteDatabase(path),
    );

    final db = await cipher.openDatabase(
      path,
      version: Schema.version,
      password: key,
      onConfigure: Schema.onConfigure,
      onCreate: Schema.onCreate,
      onUpgrade: Schema.onUpgrade,
      onDowngrade: Schema.onDowngrade,
    );
    await _checkEncrypted(db);
    if (_isIOS) await _excludeFromBackup(path);
    return AppDatabase(db);
  }

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// The same channel as MainActivity.kt / AppDelegate.swift.
  static const MethodChannel _system = MethodChannel(
    'com.alalayai.alalay/system',
  );

  /// SQLCipher answers `PRAGMA cipher_version`; plain SQLite answers nothing.
  /// An empty answer means another SQLite in the app took over and the file
  /// is not encrypted, which must never pass silently.
  static Future<void> _checkEncrypted(cipher.Database db) async {
    try {
      final rows = await db.rawQuery('PRAGMA cipher_version');
      final version = rows.isEmpty ? null : rows.first.values.first;
      if (version == null || '$version'.isEmpty) {
        AppLogger.error('Database is NOT encrypted: SQLCipher not in use');
      }
    } catch (e, stack) {
      AppLogger.error('SQLCipher check failed', e, stack);
    }
  }

  /// iOS keeps the database in Documents, which iCloud and computer backups
  /// copy. Android never backs up the app (allowBackup="false"); this keeps
  /// iOS the same. The file is encrypted and its key never leaves the phone,
  /// so a failure here is logged, not fatal.
  static Future<void> _excludeFromBackup(String path) async {
    try {
      final ok = await _system.invokeMethod<bool>('excludeFromBackup', {
        'path': path,
      });
      if (ok != true) AppLogger.warn('Database not excluded from backup.');
    } catch (e) {
      AppLogger.warn('Backup exclusion failed: $e');
    }
  }

  /// "Burahin lahat": deletes every row in every table, then compacts the
  /// database file so freed pages do not retain old data.
  Future<void> wipeAll() async {
    await db.transaction((txn) async {
      for (final table in Schema.allTables) {
        await txn.delete(table);
      }
    });
    // VACUUM cannot run inside a transaction in SQLite.
    await db.execute('VACUUM');
  }

  Future<void> close() => db.close();
}
