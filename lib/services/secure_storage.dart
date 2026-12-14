import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The secure store for the database key and the PIN.
///
/// Android: the Keystore (and the app never goes to backups). iOS: the
/// Keychain, readable once the phone has been unlocked after a restart (a
/// reminder can open the app later while it is locked) and kept on this
/// phone only, so iCloud Keychain and backups never copy it to another
/// device.
const FlutterSecureStorage alalaySecureStorage = FlutterSecureStorage(
  iOptions: IOSOptions(
    accessibility: KeychainAccessibility.first_unlock_this_device,
  ),
);
