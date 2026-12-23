# Environments (DEV / STAGING / PROD): AI handoff

| | |
|---|---|
| **Feature status** | Draft (Phase 1 built ahead of approval, agreed by the user) |
| **Current phase** | Phase 1, task 1.4 |
| **Last session** | 2026-12-23 |

## Context
Separate DEV, STAGING and PROD builds with a controlled release path. See [PRD.md](PRD.md),
[ARCHITECTURE.md](ARCHITECTURE.md), [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md), [RUNBOOK.md](RUNBOOK.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md) (Database, Privacy and security rules)
- Skills: `alalay-mvc`, `alalay-android-build-fix`

## Progress
- **Done:** tasks 1.1–1.3 on `fix/data-safety`. `flutter analyze` clean; `flutter test` 826 pass, 6 skipped.
- **Not verified:** nothing from this feature has run on a phone. A broken Android Keystore was only simulated in tests.
- **Remaining:** 1.4, 1.5 and Phases 0, 2–5.

## Next recommended action
Get PRD.md and ACCEPTANCE_CRITERIA.md approved and open question 1 answered. Then build task 1.4, or start Phase 2 with task 2.1.

## Decisions
- 2026-12-23 (user): only team phones have the app, so app IDs and the signing key can still be chosen freely.
- 2026-12-23 (user): `main` + `release/*` + tags; Firebase App Distribution.
- 2026-12-23: `LockService.checkPin` answers false and `clearPin` only logs when secure storage fails. Both would otherwise throw into the UI now that the plugin no longer resets itself.

## Blockers and open questions
See PRD.md, "Open questions" 1–6.

## Known issues
- `StringsFil.startupError` tells the senior to close and reopen the app. That does not help when an older build meets a newer database; the only fix is to install the newer build.
- `AppDatabase._checkEncrypted` only logs when the database is not encrypted.
- GitHub settings (visibility, branch rules, `AUTO_MERGE_ENABLED`) were not checked: `gh` is not installed on the laptop used.

## Files touched
`lib/services/secure_storage.dart`, `lib/services/database/{schema,app_database}.dart`,
`lib/services/privacy/lock_service.dart`, `test/services/database/{database_key_store,schema_migration}_test.dart`,
`test/services/privacy/lock_service_test.dart`, `CLAUDE.md`, `PLAN/README.md`, `PLAN/environments/*`.

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
```
