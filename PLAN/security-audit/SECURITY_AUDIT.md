# Alalay: Security Risk Assessment & Countermeasure Gap Analysis

| | |
|---|---|
| **Status** | Complete (Assessment Only — No Code Modified) |
| **Date** | 2026-12-08 |
| **Scope** | Full repository (`lib/`, `android/`, `test/`, `pubspec.yaml`, `PLAN/`, `CLAUDE.md`) |

---

## A. Executive Summary

A systematic security audit was conducted across the Alalay Flutter/Android codebase to identify potential security risks, verify existing countermeasures directly in source code and configuration, and document countermeasure gaps.

| Classification | Count | Risk IDs |
|---|---|---|
| **Protected** | 7 | RISK-05, RISK-06, RISK-08, RISK-11, RISK-12, RISK-13, RISK-17 |
| **Partially Protected** | 7 | RISK-03, RISK-04, RISK-07, RISK-09, RISK-10, RISK-14, RISK-15 |
| **Unprotected** | 3 | RISK-01, RISK-02, RISK-18 |
| **Needs Verification** | 1 | RISK-16 |
| **Total Identified Risks** | **18** | |

### Most Significant Security Concerns
1. **Missing lock enforcement on `PamilyaScreen` (RISK-01):** `CLAUDE.md` and `LockService` document that both Library and Pamilya are protected by the PIN/fingerprint lock on shared phones, but `PamilyaScreen` has no `LockGate` or lock check.
2. **No PIN brute-force protection (RISK-02):** `LockService` / `LockGate` allows unlimited, unthrottled guesses against a 4-digit PIN (`^\d{4}$`, 10,000 combinations).
3. **Release build signed with debug key & no code shrinking (RISK-18):** `android/app/build.gradle.kts` signs `release` builds with `signingConfigs.getByName("debug")` and does not enable R8/ProGuard minification.
4. **Gemini API key compiled into APK (RISK-14):** Known architectural limitation (`String.fromEnvironment('GEMINI_API_KEY')`); extractable from APK until migrated to Firebase AI Logic + App Check or a backend proxy.
5. **Sensitive data exposure in logs & unmasked PII to Gemini (RISK-09, RISK-10):** `AppLogger.warn` callers interpolate raw `$e` / `$message` into `debugPrint` (reaching `logcat` in release builds), and `NameMask` only masks configured names rather than phone numbers, addresses, or IDs in OCR text.

---

## B. Detailed Security Risk Register

| Risk ID | Category | Risk Description | Affected Component | Potential Impact | Existing Countermeasure | Evidence | Countermeasure Status | Recommended Countermeasure | Implementation Status |
|---|---|---|---|---|---|---|---|---|---|
| **RISK-01** | Auth & Authz | `PamilyaScreen` (`/pamilya`) is accessible without PIN/biometric unlock even when `sharedPhone` lock is enabled. | `lib/views/screens/pamilya/pamilya_screen.dart` | Unauthorized user on a shared phone can view family contact name, phone number, and toggle urgent alerts. | None on `PamilyaScreen` (documented in `CLAUDE.md` but not implemented in view/controller). | [pamilya_screen.dart](../../lib/views/screens/pamilya/pamilya_screen.dart) | **Unprotected** | Gate `PamilyaScreen` with `LockGate` when `Settings.needsLock` is true, sharing unlock/relock state with `LockService`. | Planned |
| **RISK-02** | Auth & Authz | Unlimited PIN guesses on `LockGate` / `LockService.checkPin` (4-digit PIN = 10,000 combinations). | `lib/services/privacy/lock_service.dart`, `lib/views/widgets/lock_gate.dart`, `lib/controllers/library_controller.dart` | An attacker with brief physical access can brute-force the 4-digit PIN in seconds/minutes. | None. `LockGate` only clears `_pin` on failure. | [lock_service.dart](../../lib/services/privacy/lock_service.dart), [lock_gate.dart](../../lib/views/widgets/lock_gate.dart) | **Unprotected** | Add exponential backoff / temporary lockout after N failed PIN attempts (persisted in secure storage/state). | Planned |
| **RISK-03** | Auth & Authz | 4-digit PIN is stored in plaintext inside `FlutterSecureStorage` rather than as a salted hash. | `lib/services/privacy/lock_service.dart` | If secure storage is compromised or backed up/inspected on rooted devices, the raw PIN is directly readable. | Stored in Android Keystore-backed `FlutterSecureStorage` under `alalai_lock_pin_v1`. | [lock_service.dart](../../lib/services/privacy/lock_service.dart) | **Partially Protected** | Store a salted cryptographic hash (e.g., PBKDF2 or SHA-256 with per-install random salt) in `FlutterSecureStorage` and verify via constant-time comparison. | Planned |
| **RISK-04** | Auth & Authz | Sensitive actions in Settings/Profile (`saveFamilyPhone`, `setUrgentAlert`, `Burahin lahat`) and `/memory-edit` do not require PIN unlock on a shared phone. | `lib/controllers/profile_controller.dart`, `lib/views/screens/settings/settings_screen.dart`, `lib/views/screens/library/memory_edit_screen.dart` | Someone sharing the phone could erase all memories/reminders or alter the emergency family phone number without knowing the PIN. | `MainShell` auto-relocks `LibraryController` on tab switch and `AppLifecycleState.paused`; `Burahin lahat` requires two confirmations. | [main_shell.dart](../../lib/views/screens/shell/main_shell.dart), [profile_controller.dart](../../lib/controllers/profile_controller.dart) | **Partially Protected** | Require PIN/biometric verification before `Burahin lahat`, changing `familyPhone`, or disabling lock when `needsLock` is true; guard `/memory-edit` if locked. | Planned |
| **RISK-05** | Auth & Authz | Biometric authentication bypass or crash on unsupported devices. | `lib/services/privacy/lock_service.dart` | Lockout or crash when device has no biometrics or platform throws. | `canUseFingerprint()` checks `isDeviceSupported()` & `canCheckBiometrics`; `authenticate()` uses `biometricOnly: true` and returns `false` on exception; PIN fallback always available. | [lock_service.dart](../../lib/services/privacy/lock_service.dart) | **Protected** | None (already sufficient). | Verified |
| **RISK-06** | Data & Privacy | Unencrypted local SQLite database exposing senior's memories, medicines, and chat history at rest. | `lib/services/database/app_database.dart` | Physical device theft or filesystem access would expose all stored personal data. | `sqflite_sqlcipher` with 256-bit `Random.secure()` key stored in Android Keystore (`alalay_db_key_v1`). (Note: `kIsWeb` dev shortcut is unencrypted, never shipped.) | [app_database.dart](../../lib/services/database/app_database.dart) | **Protected** | None for Android (ensure web target is never shipped). | Verified |
| **RISK-07** | Data & Privacy | Residual sensitive data in freed SQLite pages after `"Burahin lahat"` (`wipeAll`). | `lib/services/database/app_database.dart`, `lib/controllers/profile_controller.dart` | Deleted rows may persist in unallocated SQLite pages inside `alalay.db` until overwritten. | `wipeAll()` deletes all rows in all tables in one transaction, cancels scheduled notifications, and clears the PIN. | [app_database.dart](../../lib/services/database/app_database.dart), [profile_controller.dart](../../lib/controllers/profile_controller.dart) | **Partially Protected** | Run `VACUUM` after `wipeAll()` or delete `alalay.db` and rotate the SQLCipher key (`deleteKey()` + `createKey()`). | Planned |
| **RISK-08** | Data & Privacy | Cloud backup or device-to-device transfer leaking encrypted DB or Keystore data off-device. | `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/xml/data_extraction_rules.xml` | App database or preferences could be backed up to Google Drive or transferred to another device. | `android:allowBackup="false"`, `android:fullBackupContent="false"`, and `data_extraction_rules.xml` excludes all domains (`root`, `file`, `database`, `sharedpref`, `external`) for cloud-backup and device-transfer. | [AndroidManifest.xml](../../android/app/src/main/AndroidManifest.xml), [data_extraction_rules.xml](../../android/app/src/main/res/xml/data_extraction_rules.xml) | **Protected** | None (already sufficient). | Verified |
| **RISK-09** | Data & Privacy | Sensitive user data or exception details leaking into Android `logcat` via `AppLogger` (`debugPrint`). | `lib/utils/logger.dart`, `lib/services/call_service.dart`, `lib/services/ocr_service.dart`, `lib/services/tts_service.dart`, `lib/services/ai/local_llm_service.dart` | In release builds, `debugPrint` writes to `logcat`, readable via ADB/USB; raw `$e` or `$message` in `warn()` could echo phone numbers, file paths, or text. | `AppLogger._log` prints only `error.runtimeType` for the `error` argument; `GeminiAiService` omits `FormatException` messages. | [logger.dart](../../lib/utils/logger.dart), [call_service.dart](../../lib/services/call_service.dart), [ocr_service.dart](../../lib/services/ocr_service.dart), [tts_service.dart](../../lib/services/tts_service.dart) | **Partially Protected** | Gate `debugPrint` behind `!kReleaseMode` (or `kDebugMode`) and/or sanitize `warn()` call sites to log only `e.runtimeType`. | Planned |
| **RISK-10** | Data & Privacy | Unmasked PII (phone numbers, addresses, IDs, unconfigured names) sent to Gemini API in `Lai` transcripts or `Basahin` OCR text. | `lib/services/nlp/name_mask.dart`, `lib/services/ai/gemini_service.dart` | Sensitive PII from scanned documents (e.g., IDs, bills, prescriptions) or speech could be transmitted to Google Gemini servers. | `NameMask` replaces `seniorName` and `namesToMask` with `[PANGALANn]` before sending and restores on return; `onlineAi` toggle disables all Gemini calls. | [name_mask.dart](../../lib/services/nlp/name_mask.dart), [gemini_service.dart](../../lib/services/ai/gemini_service.dart) | **Partially Protected** | Extend masking (or add PII redaction patterns for phone numbers/emails/account numbers) before `answerDocumentQuestion` and `extractIntent` calls. | Planned |
| **RISK-11** | Input & Logic | Prompt injection via untrusted OCR document text (`Basahin`) or spoken input (`Lai`). | `lib/config/prompts.dart`, `lib/services/ai/ai_json_validator.dart` | Malicious text in a scanned document could attempt to override system instructions or inject unsafe replies. | `Prompts.documentUserTurn` strips `<<<`/`>>>` and wraps OCR text in `<<<DOCUMENT>>>` untrusted-data markers; `AiJsonValidator` enforces strict JSON schema, enums, `dosePattern`, and 3-sentence/`po` checks. | [prompts.dart](../../lib/config/prompts.dart), [ai_json_validator.dart](../../lib/services/ai/ai_json_validator.dart) | **Protected** | None (already sufficient). | Verified |
| **RISK-12** | Input & Logic | SQL injection via user-supplied search queries or entity fields. | `lib/repositories/*.dart` | Malicious input could read, modify, or corrupt SQLite tables. | All `query` and `rawQuery` calls use `?` parameter binding (`whereArgs` / parameter lists); only repositories access SQL (enforced by `mvc_imports_test.dart`). | [practice_repository.dart](../../lib/repositories/practice_repository.dart), [reminder_repository.dart](../../lib/repositories/reminder_repository.dart) | **Protected** | None (already sufficient). | Verified |
| **RISK-13** | Input & Logic | Medical advice, dosage storage/guidance, or unconfirmed data modification. | `lib/services/nlp/safety_rules.dart`, `lib/models/validation_exception.dart`, `lib/services/ai/ai_json_validator.dart`, controllers | Senior could receive unsafe dosage advice or have memories/reminders silently altered. | Offline `SafetyRules` runs before any AI call; `dosePattern` blocks doses in models and AI responses; write intents require explicit `"Oo"` confirmation (`ConfirmCard`). | [safety_rules.dart](../../lib/services/nlp/safety_rules.dart), [validation_exception.dart](../../lib/models/validation_exception.dart) | **Protected** | None (already sufficient). | Verified |
| **RISK-14** | API & Network | Gemini developer API key compiled into client APK (`String.fromEnvironment`). | `lib/config/app_config.dart`, `lib/services/ai/gemini_client.dart`, `lib/services/ai/gemini_service.dart` | Key can be extracted from a distributed APK and abused for quota/billing. | Key is gitignored (`secrets.json`), sent only over HTTPS in `x-goog-api-key` header, excluded from `GeminiHttpException`, and capped at `dailyAiRequestCap = 60` per phone. | [app_config.dart](../../lib/config/app_config.dart), [gemini_client.dart](../../lib/services/ai/gemini_client.dart), [CLAUDE.md](../../CLAUDE.md#L380) | **Partially Protected** | Restrict key to Generative Language API with quota for pilot; migrate to Firebase AI Logic + App Check or backend proxy before public release. | Planned |
| **RISK-15** | API & Network | Offline model download (`EdgeAiLocalLlmService`) lacks HTTPS scheme enforcement and file-size check. | `lib/services/ai/local_llm_service.dart`, `lib/config/app_config.dart` | If configured with an `http://` URL, download would lack transport encryption; `localModelBytes` is unused. | SHA-256 checksum (`localModelSha256`) is verified after download and mismatched files are immediately deleted (`remove()`). | [local_llm_service.dart](../../lib/services/ai/local_llm_service.dart), [app_config.dart](../../lib/config/app_config.dart) | **Partially Protected** | Enforce `Uri.parse(url).scheme == 'https'` before download and verify downloaded file byte length against `localModelBytes` when non-zero. | Planned |
| **RISK-16** | Dependencies | Vulnerable or outdated third-party packages in `pubspec.yaml` / `pubspec.lock`. | `pubspec.yaml`, `pubspec.lock` | Known CVEs in native/Dart plugins could affect app security. | Dependencies are pinned to exact versions in `pubspec.yaml` / `pubspec.lock`. | [pubspec.yaml](../../pubspec.yaml) | **Needs Verification** | Run `dart pub outdated` and dependency advisory audit in an environment with Flutter/Dart SDK installed. | Not Started |
| **RISK-17** | File & Device | Temporary camera photos or gallery screenshots retained on disk after OCR. | `lib/services/ocr_service.dart`, `lib/services/camera_service.dart`, `lib/controllers/basahin_controller.dart` | Sensitive photographed documents could remain unencrypted in app cache. | `OcrService.readFile` deletes the file in a `finally` block (`deleteQuietly`); `CameraService.pickScreenshot` passes `requestFullMetadata: false`. | [ocr_service.dart](../../lib/services/ocr_service.dart), [camera_service.dart](../../lib/services/camera_service.dart) | **Protected** | None (already sufficient). | Verified |
| **RISK-18** | Config & Deploy | Release APK signed with debug keystore and built without R8/ProGuard minification/shrinking. | `android/app/build.gradle.kts` | Release builds cannot be safely distributed; unshrunk/unobfuscated code eases reverse engineering. | `proguard-rules.pro` exists for ML Kit, but `isMinifyEnabled` / `isShrinkResources` are not set and `release` uses `signingConfigs.getByName("debug")`. | [build.gradle.kts](../../android/app/build.gradle.kts), [proguard-rules.pro](../../android/app/proguard-rules.pro) | **Unprotected** | Configure release signing via `android/key.properties` (already gitignored) and enable `isMinifyEnabled = true` and `isShrinkResources = true` for release builds. | Planned |

---

## C. Countermeasure Gap Analysis

### 1. Existing Countermeasures That Are Sufficient (Protected)
- **Database Encryption (RISK-06):** `AppDatabase.openEncrypted` uses `sqflite_sqlcipher` with a 256-bit `Random.secure()` key stored in Android Keystore via `FlutterSecureStorage`.
- **Backup & Device Transfer Exclusion (RISK-08):** `AndroidManifest.xml` disables backups and `data_extraction_rules.xml` excludes all storage domains.
- **Biometric Lock Integration (RISK-05):** `LockService` safely wraps `LocalAuthentication` (`biometricOnly: true`) with PIN fallback.
- **Prompt Injection & AI Output Validation (RISK-11, RISK-13):** `Prompts.documentUserTurn` isolates untrusted OCR text; `SafetyRules` runs offline before AI; `AiJsonValidator` and `ValidationException.dosePattern` enforce strict schema and medical-safety constraints.
- **SQL Injection Prevention (RISK-12):** All repository queries use parameterized `?` bindings, and `mvc_imports_test.dart` prevents SQL outside repositories/database.
- **Media Lifecycle (RISK-17):** `OcrService.readFile` deletes temporary images in `finally` on both success and failure.

### 2. Existing Countermeasures That Need Improvement (Partially Protected)
- **PIN Hashing (RISK-03):** `LockService` uses `FlutterSecureStorage`, but stores the 4-digit PIN in plaintext instead of a salted hash.
- **Shared-Phone Action Gating (RISK-04):** `MainShell` auto-relocks `LibraryController`, but `ProfileController` allows `Burahin lahat` and `saveFamilyPhone` without PIN confirmation when `needsLock` is active.
- **Secure Wipe (RISK-07):** `AppDatabase.wipeAll()` deletes all table rows, but does not `VACUUM` or delete/re-key the SQLCipher database file.
- **Release Logging Hygiene (RISK-09):** `AppLogger` omits `error.toString()` for the `error` param, but `debugPrint` still runs in release builds and several `warn()` calls interpolate `$e` or `$message`.
- **PII Masking Scope (RISK-10):** `NameMask` masks configured names, but does not redact phone numbers, emails, or IDs from OCR text sent to Gemini.
- **API Key Extraction Risk (RISK-14):** `HttpGeminiClient` protects the key in transit and logs, and `GeminiAiService` caps daily calls, but the key is still compiled into the APK.
- **Model Download Validation (RISK-15):** `EdgeAiLocalLlmService` verifies SHA-256, but does not enforce `https://` or verify `localModelBytes`.

### 3. Risks Without Countermeasures (Unprotected)
- **Pamilya Lock Enforcement (RISK-01):** `PamilyaScreen` has no `LockGate` or lock check.
- **PIN Brute-Force Protection (RISK-02):** No attempt counter, delay, or lockout on `LockService` / `LockGate`.
- **Release Signing & Code Shrinking (RISK-18):** `release` buildType uses debug signing and lacks `isMinifyEnabled` / `isShrinkResources`.

### 4. Risks Requiring Further Verification (Needs Verification)
- **Third-Party Dependency Vulnerabilities (RISK-16):** `flutter` / `dart` CLI is not on `PATH` in this environment, so `dart pub outdated` and `flutter test` could not be executed during this audit.

---

## D. Security Test Coverage Assessment

| Countermeasure / Area | Existing Test File(s) | Coverage Assessment |
|---|---|---|
| Architecture & SQL boundary | `test/architecture/mvc_imports_test.dart` | Enforces layer boundaries and keeps SQL inside `repositories/` and `services/database/`. |
| PIN format & storage | `test/services/privacy/lock_service_test.dart` | Tests `hasPin`, `setPin` (`^\d{4}$`), `checkPin`, `clearPin`. **Missing:** brute-force lockout tests, salted hash tests, `PamilyaScreen` lock tests. |
| SafetyRules & medical/urgent | `test/services/nlp/safety_rules_test.dart` | Tests urgent, medical, and near-miss phrases. |
| Scam detection | `test/services/nlp/scam_detector_test.dart` | Tests OTP/PIN, suspicious links, and prize claims. |
| Name masking | `test/services/nlp/name_mask_and_local_questions_test.dart` | Tests `NameMask` masking/unmasking. **Missing:** phone/ID/email redaction tests. |
| Gemini client & service | `test/services/ai/gemini_client_test.dart`, `test/services/ai/gemini_service_test.dart`, `test/services/ai/ai_json_validator_test.dart` | Tests header-only API key, exception sanitization, daily cap, JSON validation, `dosePattern` rejection. |
| Local LLM checksum | `test/services/ai/local_llm_service_test.dart` | Tests SHA-256 verification and file deletion on mismatch. **Missing:** HTTPS scheme and `localModelBytes` size checks. |
| DB schema & migrations | `test/services/database/schema_migration_test.dart` | Tests schema creation and migrations on `sqflite_common_ffi`. |

---

## E. Security Risk and Countermeasure Checklist

### Per-Risk Verification Status
For all 18 risks (`RISK-01` through `RISK-18`):
- [x] Risk identified and documented.
- [x] Existing implementation investigated.
- [x] Existing countermeasure verified, if applicable.
- [x] Countermeasure effectiveness assessed.
- [x] Risk classification assigned.
- [x] Evidence and affected files documented.

### A. Risks with Existing Countermeasures (Protected — Do Not Create Implementation Tasks)
- [x] **RISK-05** — Biometric authentication fallback & error handling (`LockService` in `lib/services/privacy/lock_service.dart`). Verified in source.
- [x] **RISK-06** — SQLCipher DB encryption with Keystore-backed 256-bit key (`AppDatabase.openEncrypted` in `lib/services/database/app_database.dart`). Verified in source.
- [x] **RISK-08** — Android backup & device-transfer exclusion (`AndroidManifest.xml`, `data_extraction_rules.xml`). Verified in config.
- [x] **RISK-11** — Prompt injection framing & strict JSON/output validation (`Prompts.documentUserTurn` in `lib/config/prompts.dart`, `AiJsonValidator` in `lib/services/ai/ai_json_validator.dart`). Verified in source and tests.
- [x] **RISK-12** — Parameterized SQL queries & repository-only SQL (`practice_repository.dart`, `reminder_repository.dart`, `mvc_imports_test.dart`). Verified in source.
- [x] **RISK-13** — Offline `SafetyRules`, `dosePattern` rejection, and write confirmation (`safety_rules.dart`, `validation_exception.dart`). Verified in source and tests.
- [x] **RISK-17** — Immediate temp photo/screenshot deletion after OCR (`OcrService.readFile` in `lib/services/ocr_service.dart`, `CameraService.pickScreenshot`). Verified in source.

### B. Risks with Incomplete Countermeasures (Partially Protected — Improvement Tasks)
- [ ] **RISK-03** — Plaintext PIN in `FlutterSecureStorage`. *Existing:* Keystore-backed `FlutterSecureStorage`. *Missing:* Salted cryptographic hash before storage.
- [ ] **RISK-04** — Unprotected sensitive Settings/Profile actions on shared phone. *Existing:* `MainShell` auto-relocks Library; 2-step erase confirmation. *Missing:* PIN gate before `Burahin lahat` / `saveFamilyPhone` / `/memory-edit` when `needsLock` is active.
- [ ] **RISK-07** — Residual SQLite pages after `"Burahin lahat"`. *Existing:* Transactional row deletion in `wipeAll()`. *Missing:* `VACUUM` or DB file deletion + SQLCipher key rotation.
- [ ] **RISK-09** — `AppLogger` `debugPrint` in release builds & `$e` interpolation. *Existing:* `error` param logs `runtimeType` only. *Missing:* Release-mode suppression of `debugPrint` and sanitization of `warn()` messages.
- [ ] **RISK-10** — Incomplete PII masking to Gemini. *Existing:* `NameMask` masks `seniorName` & `namesToMask`. *Missing:* Redaction of phone numbers, emails, and IDs in OCR/chat text.
- [ ] **RISK-14** — Gemini API key compiled into APK. *Existing:* `x-goog-api-key` header, HTTPS, daily cap, no error-body logging. *Missing:* Google Cloud API/app restriction (operational) and migration to Firebase AI Logic + App Check or backend proxy.
- [ ] **RISK-15** — Local LLM download lacks HTTPS & byte-size verification. *Existing:* SHA-256 verification and delete-on-mismatch. *Missing:* `https://` scheme check and `localModelBytes` size check.

### C. Risks Without Countermeasures (Unprotected — New Implementation Tasks)
- [ ] **RISK-01** — `PamilyaScreen` has no `LockGate` or lock check. *Impact:* Shared-phone access to family contact & urgent-alert settings. *Proposed:* Gate `PamilyaScreen` with `LockGate` when `needsLock` is true.
- [ ] **RISK-02** — No PIN brute-force rate limiting or lockout. *Impact:* Rapid offline guessing of 4-digit PIN. *Proposed:* Exponential backoff / lockout after failed attempts in `LockService`.
- [ ] **RISK-18** — Release APK uses debug signing config and lacks R8/ProGuard shrinking. *Impact:* Insecure release signing and unshrunk/unobfuscated bytecode. *Proposed:* Configure `key.properties` release signing and enable `isMinifyEnabled` + `isShrinkResources`.

### D. Risks Requiring Further Verification (Needs Verification)
- [ ] **RISK-16** — Third-party package vulnerability status (`pubspec.yaml` / `pubspec.lock`). *Required:* Run `dart pub outdated` and `flutter test` / `flutter analyze` in an environment with Flutter/Dart SDK on `PATH`.

### Final Checklist Summary
- **Total risks identified:** 18
- **Total risks with existing effective countermeasures (Protected):** 7
- **Total risks with incomplete countermeasures (Partially Protected):** 7
- **Total risks without countermeasures (Unprotected):** 3
- **Total risks requiring verification (Needs Verification):** 1
- **Total countermeasure improvements needed:** 7
- **Total new countermeasures needed:** 3
