# Security Hardening & Countermeasure Gaps: implementation plan

| | |
|---|---|
| **Status** | Draft |
| **Requires** | `PRD.md` at **Approved** before Phase 1 starts |
| **Last updated** | 2026-12-08 |

## Phase overview

| # | Phase | Status | Depends on | Risk IDs |
|---|---|---|---|---|
| 1 | Release logging & DB secure wipe (`utils/`, `services/database/`) | Not Started | none | RISK-07, RISK-09 |
| 2 | LockService hardening (salted PIN hash + brute-force lockout) | Not Started | none | RISK-02, RISK-03 |
| 3 | Pamilya, Profile, and MemoryEdit lock enforcement | Not Started | 2 | RISK-01, RISK-04 |
| 4 | Network & AI privacy hardening (`local_llm_service`, `name_mask`) | Not Started | none | RISK-10, RISK-15 |
| 5 | Android release signing, R8 shrinking, & dependency audit | Not Started | none | RISK-16, RISK-18 |

---

## Phase 1: Release logging & DB secure wipe

**Objective:** Prevent sensitive data from reaching `logcat` in release builds and ensure `"Burahin lahat"` leaves no recoverable SQLite pages.

**Files:**
- `lib/utils/logger.dart` (edit)
- `lib/services/call_service.dart`, `lib/services/ocr_service.dart`, `lib/services/tts_service.dart`, `lib/services/ai/local_llm_service.dart` (edit — sanitize `warn` messages)
- `lib/services/database/app_database.dart` (edit — `VACUUM` or key rotation on `wipeAll()`)
- `test/services/database/schema_migration_test.dart` (edit — verify `wipeAll()` leaves empty DB)

**Tasks:**
- [ ] 1.1 Gate `debugPrint` in `AppLogger._log` behind `!kReleaseMode` (and sanitize `$e` interpolation in `warn()` callers).
- [ ] 1.2 Execute `VACUUM` after `wipeAll()` transaction in `AppDatabase.wipeAll()`.

**Tests / validation:**
- [ ] Unit test verifying `wipeAll()` clears all tables and `VACUUM` succeeds without error.
- [ ] `flutter analyze` clean · `flutter test` green.

---

## Phase 2: LockService hardening (salted PIN hash + brute-force lockout)

**Objective:** Hash stored PINs with a per-install random salt using `package:crypto` and enforce progressive lockout after failed attempts.

**Files:**
- `lib/services/privacy/lock_service.dart` (edit)
- `lib/views/widgets/lock_gate.dart` (edit — display cooldown state when locked out)
- `lib/utils/strings_fil.dart` / `lib/utils/reply_templates.dart` (edit — Filipino lockout message if needed)
- `test/services/privacy/lock_service_test.dart` (edit)

**Tasks:**
- [ ] 2.1 Replace plaintext `alalai_lock_pin_v1` storage with salted SHA-256/PBKDF2 hash + constant-time comparison; migrate legacy 4-digit values on read.
- [ ] 2.2 Add attempt counter and progressive cooldown in `LockService` (using injected `Clock` for testability) and surface cooldown state in `LockGate`.

**Tests / validation:**
- [ ] `test/services/privacy/lock_service_test.dart` proves stored value is not plaintext, legacy PIN migrates, and lockout blocks guesses during cooldown.
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes if replies added.

---

## Phase 3: Pamilya, Profile, and MemoryEdit lock enforcement

**Objective:** Ensure `PamilyaScreen`, `/memory-edit`, and destructive Settings/Profile actions enforce the shared-phone lock when `needsLock` is true.

**Files:**
- `lib/controllers/profile_controller.dart` (edit — lock/unlock state or PIN check for `PamilyaScreen` & `Burahin lahat` / `saveFamilyPhone`)
- `lib/views/screens/pamilya/pamilya_screen.dart` (edit — render `LockGate` when locked)
- `lib/views/screens/library/memory_edit_screen.dart` (edit — guard if `LibraryController.locked`)
- `lib/views/screens/shell/main_shell.dart` (edit — relock Pamilya on background/leave)
- `test/views/library_profile_screen_test.dart` / new Pamilya lock widget test (edit/new)

**Tasks:**
- [ ] 3.1 Gate `PamilyaScreen` with `LockGate` when `needsLock` is true and relock on `AppLifecycleState.paused` / route exit.
- [ ] 3.2 Require PIN/biometric verification before `"Burahin lahat"` and `saveFamilyPhone` when `needsLock` is true.
- [ ] 3.3 Guard `MemoryEditScreen` against direct navigation while `LibraryController.locked` is true.

**Tests / validation:**
- [ ] Widget tests proving `PamilyaScreen` shows `LockGate` when `needsLock` is true and unlocks on valid PIN/biometric.
- [ ] `flutter test test/architecture/` passes.

---

## Phase 4: Network & AI privacy hardening

**Objective:** Enforce HTTPS and byte-size verification on offline model downloads and extend pre-Gemini PII redaction.

**Files:**
- `lib/services/ai/local_llm_service.dart` (edit)
- `lib/services/nlp/name_mask.dart` (edit)
- `test/services/ai/local_llm_service_test.dart` (edit)
- `test/services/nlp/name_mask_and_local_questions_test.dart` (edit)

**Tasks:**
- [ ] 4.1 Reject non-`https` URLs in `EdgeAiLocalLlmService.download()` and verify `File(path).length()` against `AppConfig.localModelBytes` when `> 0`.
- [ ] 4.2 Add regex redaction for phone numbers and email addresses in `NameMask` (or a dedicated `PiiMask` helper).

**Tests / validation:**
- [ ] `local_llm_service_test.dart` proves `http://` URLs and mismatched file sizes are rejected and deleted.
- [ ] `name_mask_and_local_questions_test.dart` proves phone numbers/emails are masked before Gemini.

---

## Phase 5: Android release signing, R8 shrinking, & dependency audit

**Objective:** Configure release signing via `key.properties`, enable R8 shrinking/obfuscation, and run dependency vulnerability/outdated checks.

**Files:**
- `android/app/build.gradle.kts` (edit)
- `android/app/proguard-rules.pro` (review/edit if needed)

**Tasks:**
- [ ] 5.1 Configure `signingConfigs.release` in `android/app/build.gradle.kts` reading `android/key.properties` (with safe check if absent).
- [ ] 5.2 Enable `isMinifyEnabled = true` and `isShrinkResources = true` in `buildTypes.release` and verify release APK builds cleanly.
- [ ] 5.3 Run `dart pub outdated`, `flutter analyze`, and `flutter test` in an environment with Flutter SDK on `PATH` (resolves RISK-16).

**Tests / validation:**
- [ ] `flutter build apk --release` succeeds with R8 enabled.
- [ ] `flutter analyze` and `flutter test` pass.
