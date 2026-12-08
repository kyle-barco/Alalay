# Security Hardening & Countermeasure Gaps: acceptance criteria

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-08 |

## PRD requirements

| ID | Pri | Acceptance criterion | Evidence | Status |
|---|---|---|---|---|
| CC-06 | Must | Shared-phone lock gates Library and Pamilya (and destructive Profile/Settings actions) while never locking Home, Lai, or Paalala reminders | Pending implementation & tests | ☐ |
| NF-09 | Must | No PII, transcripts, or sensitive exceptions leak to release logs (`logcat`) | Pending implementation & tests | ☐ |
| NF-10 | Must | Only minimum masked text is sent to Gemini; temp OCR images are deleted | Pending implementation & tests | ☐ |
| SE-02 | Must | `"Burahin lahat"` requires two confirmations and leaves no recoverable rows/pages on disk | Pending implementation & tests | ☐ |
| FR-1 | Must | `PamilyaScreen` shows `LockGate` when `Settings.needsLock` is true and relocks on leave/background (RISK-01) | Pending implementation & tests | ☐ |
| FR-2 | Must | `LockService` / `LockGate` enforces failed-attempt tracking and cooldown after consecutive failures (RISK-02) | Pending implementation & tests | ☐ |
| FR-3 | Should | `LockService` stores salted PIN hash instead of plaintext and migrates legacy PINs (RISK-03) | Pending implementation & tests | ☐ |
| FR-4 | Should | Sensitive Profile/Settings actions (`Burahin lahat`, `saveFamilyPhone`) and `/memory-edit` enforce lock verification (RISK-04) | Pending implementation & tests | ☐ |
| FR-5 | Should | `AppDatabase.wipeAll()` runs `VACUUM` (or rotates/deletes DB file/key) after clearing rows (RISK-07) | Pending implementation & tests | ☐ |
| FR-6 | Must | `AppLogger` suppresses `debugPrint` in release builds and sanitizes `warn()` messages (RISK-09) | Pending implementation & tests | ☐ |
| FR-7 | Could | `NameMask` / pre-Gemini filter redacts phone numbers, emails, and ID-like sequences (RISK-10) | Pending implementation & tests | ☐ |
| FR-8 | Should | `EdgeAiLocalLlmService.download()` enforces `https://` and verifies `localModelBytes` (RISK-15) | Pending implementation & tests | ☐ |
| FR-9 | Must | `android/app/build.gradle.kts` configures release signing via `key.properties` and enables `isMinifyEnabled = true` and `isShrinkResources = true` (RISK-18) | Pending implementation & tests | ☐ |

## User flows
1. **Shared-phone unlock (`PamilyaScreen` & `LibraryScreen`):** User opens tab when `needsLock` is true → sees `LockGate` → enters 4-digit PIN or biometric → content unlocks → leaving tab or backgrounding app relocks.
2. **Failed PIN cooldown:** User enters wrong PIN repeatedly → after threshold, `LockGate` shows cooldown message and blocks further guesses until cooldown expires; Home, Lai, and Paalala remain accessible.
3. **Protected erase (`Burahin lahat`):** User taps `"Burahin lahat"` when `needsLock` is true → verifies PIN/biometric + two confirmations → DB tables cleared and `VACUUM`ed, notifications cancelled, PIN cleared, navigates to Setup.

## Edge cases
- [ ] Legacy plaintext PIN in `alalai_lock_pin_v1` migrates cleanly without locking out existing users.
- [ ] App restart during PIN cooldown preserves lockout state.
- [ ] Direct navigation to `/memory-edit` or `/pamilya` while locked does not bypass `LockGate`.
- [ ] HTTP model URL or mismatched `localModelBytes` deletes partial file and returns `false`.
- [ ] Release Gradle build works when `android/key.properties` is present (and documents setup if absent).

## Error handling
- [ ] Failed PIN or lockout speaks/displays Filipino feedback from `ReplyTemplates` / `StringsFil` with `FeedbackPattern.error`.
- [ ] Failed model download or checksum/size mismatch cleans up temp file and surfaces failure state without crashing.

## UI / accessibility
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget

## Tests required
- [ ] `test/services/privacy/lock_service_test.dart`: salted hash, legacy migration, brute-force cooldown
- [ ] `test/views/library_profile_screen_test.dart` (and/or Pamilya lock test): `PamilyaScreen` lock, `ProfileController` PIN gate, `/memory-edit` guard
- [ ] `test/services/database/schema_migration_test.dart`: `wipeAll()` + `VACUUM`
- [ ] `test/services/ai/local_llm_service_test.dart`: HTTPS scheme + `localModelBytes` size check
- [ ] `test/services/nlp/name_mask_and_local_questions_test.dart`: phone/email/ID redaction

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] `IMPLEMENTATION_PLAN.md` phases all Completed; `AI_HANDOFF.md` updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone
- [ ] `PLAN/README.md` index row set to **Done**
