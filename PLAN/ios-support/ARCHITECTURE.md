# iOS support: architecture

## Where platform differences live
Only in services and native code. Controllers and views stay platform-free and read the
difference through service methods that fakes control in tests.

| Concern | Android | iOS | Seam |
|---|---|---|---|
| Permissions | permission_handler + `system` channel (full-screen) | permission_handler; mic = microphone + speech | `PermissionService.appliesHere` → `SetupController.shownPermissions` |
| Alarms | exact/inexact alarm channels, full-screen intent | time-sensitive local notifications, 64 pending max | `NotificationService.maxPending` → `PaalalaController.keepSoonest` |
| TTS | Google TTS, `isLanguageInstalled` | AVSpeechSynthesizer, shared `playAndRecord` session | `FlutterTtsService(isIOS)` |
| Speech errors | `error_speech_timeout`, `error_network` … | `error_retry`, `error_assets_not_installed`, `error_speech_recognizer_connection_*` | `SpeechResult` getters |
| Camera frames | NV21 | BGRA8888 | `CameraService.averageLuma(bgra:)` |
| Secure storage | Keystore | Keychain, `first_unlock_this_device` | `alalaySecureStorage` |
| Backup | `allowBackup="false"` | `excludeFromBackup` on the `system` channel | `AppDatabase.openEncrypted` |
| Wide screens | — | iPad | `ContentColumn` in `MaterialApp.builder` |

## Native project
- `ios/Runner/AppDelegate.swift`: implicit Flutter engine, notification-centre delegate, `com.alalayai.alalay/system` channel (`excludeFromBackup`).
- `ios/Runner/Info.plist`: Filipino usage strings (camera, microphone, speech, photos, Face ID), `tel` query scheme.
- `ios/Runner/Runner.entitlements`: time-sensitive notifications, increased memory limit, extended virtual addressing.
- `ios/Podfile`: iOS 15, static frameworks, permission macros (fallback). SPM carries every other plugin.
- `ios/scripts/fetch_mlkit_bundle.sh` + "Copy ML Kit resources" build phase: ML Kit's `LatinOCRResources.bundle`, SHA-256 pinned.

## Startup sequence (unchanged order)
`main` → `AppDatabase.openEncrypted` (key via `DatabaseKeyStore.keyFor`, cipher check, iOS backup exclusion) → settings → `FlutterNotificationService.init` (Darwin settings, no permission prompt) → `runApp` → reminder tap routing.
