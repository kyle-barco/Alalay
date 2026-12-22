# iOS support: acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-12-14) |
| **PRD IDs** | NF-12, SU-07, SU-08, PA-01–PA-03, BA-03, CH-01, CC-01, NF-07, NF-09 |

## Criteria
| # | Criterion | How checked | Done |
|---|---|---|---|
| AC-1 | `flutter build ios --simulator --debug --no-codesign` succeeds | CI `build-ios` job (Mac), runs 67 and 68 | ☑ 2026-12-15 |
| AC-2 | Android still builds and all tests that passed before still pass | `flutter build apk --debug`, `flutter test` | ☑ 2026-12-14 |
| AC-3 | On an iPhone, Setup shows microphone, notifications and camera only; Susunod unlocks with microphone + notifications | `test/controllers/setup_controller_test.dart` "on an iPhone"; device | ☑ test / ☐ device |
| AC-4 | iOS microphone = microphone + speech recognition permission | `ConcretePermissionService`; device | ☐ device |
| AC-5 | No more than 60 Paalala alarms pending on iOS, soonest kept, stable across syncs | `paalala_controller_test.dart` "iOS 64-notification limit" | ☑ |
| AC-6 | iOS reminder shows a banner with sound while the app is open and while locked; breaks through Focus | device | ☐ |
| AC-7 | Tapping a reminder (warm and cold start) opens Paalala | device | ☐ |
| AC-8 | Lai speaks through the speaker with the Silent switch on, also right after listening | `tts_service_test.dart`; device | ☑ test / ☐ device |
| AC-9 | Basahin OCR reads a printed page on iPhone; brightness guidance uses BGRA luma | `camera_service_test.dart`; device | ☑ test / ☐ device |
| AC-10 | DB key and PIN in Keychain with `first_unlock_this_device`; a fresh install clears leftovers; DB excluded from backup; `PRAGMA cipher_version` non-empty | `database_key_store_test.dart`; device log | ☑ test / ☐ device |
| AC-11 | iPad: content in a ≤600-wide centred column; no overflow at 2.2× | `test/views/tablet_layout_test.dart` | ☑ |
| AC-12 | Face ID / Touch ID unlocks the Library lock | device | ☐ |

## Edge cases
- Notification permission denied on iOS: Setup's required row stays unchecked and explains the fix (same flow as Android).
- No Filipino recognizer on iOS: listen fails with `listen_failed` / SU-08 reports Filipino unsupported.
- Reinstall on iOS: the Keychain survives, so the fresh-install path clears the old PIN and key.

## Definition of done
AC-1 to AC-12 checked; `flutter analyze` adds no issues; `alalay-acceptance-check` run; phone check on an iPhone.
