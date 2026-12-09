# Security Hardening & Countermeasure Gaps: implementation plan

| | |
|---|---|
| **Status** | Built, check pending |
| **Requires** | `PRD.md` at **Approved** before Phase 1 starts |
| **Last updated** | 2026-12-08 |

## Phase overview

| # | Phase | Status | Depends on | Risk IDs |
|---|---|---|---|---|
| 1 | Release logging & DB secure wipe (`utils/`, `services/database/`) | Completed | none | RISK-07, RISK-09 |
| 2 | LockService hardening (salted PIN hash + brute-force lockout) | Completed | none | RISK-02, RISK-03 |
| 3 | Pamilya, Profile, and MemoryEdit lock enforcement | Completed | 2 | RISK-01, RISK-04 |
| 4 | Network & AI privacy hardening (`local_llm_service`, `name_mask`) | Completed | none | RISK-10, RISK-15 |
| 5 | Android release signing, R8 shrinking, & dependency audit | Partial (release APK build & keystore provisioning pending) | none | RISK-16, RISK-18 |

---

## Phase 1: Release logging & DB secure wipe

**Files:** `lib/utils/logger.dart`, `lib/services/call_service.dart`, `lib/services/ocr_service.dart`, `lib/services/tts_service.dart`, `lib/services/ai/local_llm_service.dart`, `lib/services/database/app_database.dart`, `test/services/database/schema_migration_test.dart`

- [x] 1.1 Gate `developer.log` and `debugPrint` in `AppLogger._log` behind `if (kReleaseMode) return;` and sanitize `$e`/`$message` interpolation in `warn()` callers.
- [x] 1.2 Execute `await db.execute('VACUUM');` after `wipeAll()` transaction in `AppDatabase.wipeAll()`.

## Phase 2: LockService hardening (salted PIN hash + brute-force lockout)

**Files:** `lib/services/privacy/lock_service.dart`, `test/helpers/fakes.dart`, `test/services/privacy/lock_service_test.dart`

- [x] 2.1 Replace plaintext `alalai_lock_pin_v1` storage with PBKDF2-HMAC-SHA256 (10,000 iterations, 16-byte random salt, `v2:<saltHex>:<hashHex>`) + constant-time comparison; migrate legacy 4-digit PINs transparently on successful `checkPin`.
- [x] 2.2 Add persistent failed-attempt counter and progressive cooldown (`maxFailedAttempts = 5`, `baseCooldown = 30s`, `maxCooldown = 300s`) using injected `Clock`.

## Phase 3: Pamilya, Profile, and MemoryEdit lock enforcement

**Files:** `lib/controllers/profile_controller.dart`, `lib/controllers/library_controller.dart`, `lib/views/screens/pamilya/pamilya_screen.dart`, `lib/views/screens/settings/settings_screen.dart`, `lib/views/screens/library/memory_edit_screen.dart`, `lib/views/widgets/lock_gate.dart`, `test/controllers/library_and_profile_controller_test.dart`, `test/views/lists_and_settings_test.dart`

- [x] 3.1 Gate `PamilyaScreen` with `LockGate` when `needsLock` is true and relock on `AppLifecycleState.paused` / `dispose`.
- [x] 3.2 Guard `ProfileController` (`saveFamilyPhone`, `setUrgentAlert`, `startErase`, `confirmErase`) and gate sensitive `SettingsScreen` section with `LockGate` when `locked` is true.
- [x] 3.3 Guard `LibraryController` (`requestDelete`, `requestEdit`, `confirm`) and `MemoryEditScreen` when `locked` is true.

## Phase 4: Network & AI privacy hardening

**Files:** `lib/services/ai/local_llm_service.dart`, `lib/services/nlp/name_mask.dart`, `test/services/ai/local_llm_service_test.dart`, `test/services/nlp/name_mask_and_local_questions_test.dart`

- [x] 4.1 Reject non-`https` URLs in `EdgeAiLocalLlmService.download()` and verify `File(path).length()` against `expectedBytes` (`AppConfig.localModelBytes`) when `> 0`.
- [x] 4.2 Extend `NameMask` to mask and unmask email addresses (`[EMAILn]`) and Philippine/international phone numbers (`[TELEPONOn]`) without altering ordinary dates/numbers.

## Phase 5: Android release signing, R8 shrinking, & dependency audit

**Files:** `android/app/build.gradle.kts`

- [x] 5.1 Configure `signingConfigs.release` in `android/app/build.gradle.kts` reading `android/key.properties` when present (falling back to `debug` only when absent).
- [x] 5.2 Enable `isMinifyEnabled = true` and `isShrinkResources = true` in `buildTypes.release`.
- [ ] 5.3 Provision `android/key.properties` and verify `flutter build apk --release`.
- [x] 5.4 Run `dart pub outdated` (5 direct dependencies outdated, 23 transitive upgradable); CVE advisory review / selective upgrades remain open.
