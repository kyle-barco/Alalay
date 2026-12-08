import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:sqflite_sqlcipher/sqflite.dart' as cipher;
import 'package:sqflite_sqlcipher/sqlite_api.dart' show OpenDatabaseOptions;

import '../../utils/logger.dart';
import 'schema.dart';

export 'package:sqflite_sqlcipher/sqlite_api.dart'
    show ConflictAlgorithm, Database, Transaction;

/// Creates and keeps the SQLCipher key in the Android Keystore.
///
/// The key is 32 random bytes (256 bits) from a secure random generator,
/// created on first launch. It is never hard-coded and never derived from
/// anything the senior must remember.
class DatabaseKeyStore {
  DatabaseKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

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
        ),
      );
      return AppDatabase(db);
    }
    final store = keyStore ?? DatabaseKeyStore();
    final path = p.join(await cipher.getDatabasesPath(), fileName);

    var key = await store.readKey();
    if (key == null) {
      if (await File(path).exists()) {
        // The key is gone (for example, app data partly cleared), so the old
        // file can never be decrypted. Start fresh instead of crashing.
        AppLogger.warn('Database key missing; recreating the database.');
        await cipher.deleteDatabase(path);
      }
      key = await store.createKey();
    }

    final db = await cipher.openDatabase(
      path,
      version: Schema.version,
      password: key,
      onConfigure: Schema.onConfigure,
      onCreate: Schema.onCreate,
      onUpgrade: Schema.onUpgrade,
    );
    return AppDatabase(db);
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
