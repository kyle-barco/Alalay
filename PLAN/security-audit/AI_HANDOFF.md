# Security Hardening & Countermeasure Gaps: AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending |
| **Current phase** | Phases 1–4 completed; Phase 5 Gradle config done (release APK build & dependency CVE review open) |
| **Last session** | 2026-12-08 |

## Context
Implemented security remediations for Phases 1–4 and Phase 5 Gradle configuration on branch `fix/security-check` following approval of [PRD.md](PRD.md) and [ACCEPTANCE_CRITERIA.md](ACCEPTANCE_CRITERIA.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md)
- [SECURITY_AUDIT.md](SECURITY_AUDIT.md)
- [PRD.md](PRD.md)
- [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`

## Progress
- **Done:**
  - **Phase 1 (`RISK-07`, `RISK-09`):** `AppLogger._log` suppressed in `kReleaseMode`; `warn()` callers sanitized; `AppDatabase.wipeAll()` runs `VACUUM` after transaction (`schema_migration_test.dart` passed).
  - **Phase 2 (`RISK-02`, `RISK-03`):** `LockService` uses PBKDF2-HMAC-SHA256 salted PIN hashing with legacy migration and 5-attempt/30s progressive lockout persisted in `FlutterSecureStorage` (`lock_service_test.dart` passed).
  - **Phase 3 (`RISK-01`, `RISK-04`):** `PamilyaScreen`, `SettingsScreen` sensitive section, `ProfileController`, `LibraryController`, and `MemoryEditScreen` enforce `needsLock` (`library_and_profile_controller_test.dart`, `library_profile_screen_test.dart`, `lists_and_settings_test.dart`).
  - **Phase 4 (`RISK-10`, `RISK-15`):** `EdgeAiLocalLlmService.download()` enforces HTTPS and `expectedBytes`; `NameMask` masks/unmasks emails and phone numbers (`local_llm_service_test.dart`, `name_mask_and_local_questions_test.dart` passed).
  - **Phase 5 (`RISK-16`, `RISK-18`):** `android/app/build.gradle.kts` loads `android/key.properties` when present and enables `isMinifyEnabled = true` + `isShrinkResources = true`. `dart pub outdated` executed.
- **In progress:** Final test/analyze verification.
- **Remaining:**
  - Provision `android/key.properties` and verify `flutter build apk --release` (`RISK-18`).
  - Review `dart pub outdated` packages for CVEs/compatibility (`RISK-16`).
  - Run `alalay-acceptance-check` and phone verification.
  - Pre-public-release migration of Gemini API key to Firebase AI Logic + App Check (`RISK-14`, deferred).

## Next recommended action
Provision `android/key.properties`, run `flutter build apk --release`, review `dart pub outdated` advisories, and run `alalay-acceptance-check` on a physical Android device.

## Decisions
- 2026-12-08: `PamilyaScreen` and `SettingsScreen` use `ProfileController` lock state (independent of `LibraryController`), auto-relocking on `AppLifecycleState.paused` and `dispose`.
- 2026-12-08: `LockService` enforces a 5-failure threshold with 30s base progressive cooldown (capped at 300s), persisted in `FlutterSecureStorage`.
- 2026-12-08: `android/app/build.gradle.kts` falls back to `debug` signing only when `android/key.properties` is absent.
- 2026-12-08: `RISK-14` (Gemini API key in APK → Firebase AI Logic + App Check) remains deferred to the pre-public-release milestone.

## Blockers and open questions
- `android/key.properties` is not present in the workspace, so release APK signing with a production keystore could not be tested.
- Pre-existing failure in `test/services/nlp/text_matcher_test.dart:38` (`wordsMatch by length 8+ letters allow 2 edits`) was present before remediation and left untouched (outside security scope).

## Files touched
- `lib/utils/logger.dart`
- `lib/services/call_service.dart`
- `lib/services/ocr_service.dart`
- `lib/services/tts_service.dart`
- `lib/services/ai/local_llm_service.dart`
- `lib/services/database/app_database.dart`
- `lib/services/privacy/lock_service.dart`
- `lib/services/nlp/name_mask.dart`
- `lib/controllers/profile_controller.dart`
- `lib/controllers/library_controller.dart`
- `lib/views/widgets/lock_gate.dart`
- `lib/views/screens/pamilya/pamilya_screen.dart`
- `lib/views/screens/settings/settings_screen.dart`
- `lib/views/screens/library/memory_edit_screen.dart`
- `android/app/build.gradle.kts`
- `test/helpers/fakes.dart`
- `test/services/database/schema_migration_test.dart`
- `test/services/privacy/lock_service_test.dart`
- `test/services/ai/local_llm_service_test.dart`
- `test/services/nlp/name_mask_and_local_questions_test.dart`
- `test/controllers/library_and_profile_controller_test.dart`
- `test/views/lists_and_settings_test.dart`
- `PLAN/security-audit/*`, `PLAN/README.md`
