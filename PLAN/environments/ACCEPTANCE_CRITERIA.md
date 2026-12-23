# Environments (DEV / STAGING / PROD): acceptance criteria

| | |
|---|---|
| **Status** | Draft |
| **Last updated** | 2026-12-23 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| NF-09 | — | Only on the phone, in an encrypted SQLite database; no audio stored | | ☐ |
| NF-10 | — | Only the transcript and last three turns, OCR text, or retrieved records | | ☐ |
| NF-11 | — | No saved memory or log is lost; writes use transactions | | ☐ |

## Feature requirements

| ID | Done when | Evidence | Status |
|---|---|---|---|
| FR-1 | `adb shell pm list packages com.alalayai.alalay` lists three apps. A memory and a PIN saved in DEV do not appear in the other two | Needs phone check | ☐ |
| FR-2 | `flutter build apk --release --flavor prod --dart-define-from-file=secrets.dev.json` fails and names both environments | | ☐ |
| FR-3 | Unit tests: unknown flavor, wrong `APP_ENV`, missing key in staging/prod and the PROD key in dev/staging all throw; plain `flutter run` still starts offline | | ☐ |
| FR-4 | `flutter build apk --release --flavor staging` fails on a laptop without the staging key | | ☐ |
| FR-5 | A workflow on a feature branch that asks for the `production` environment is rejected | | ☐ |
| FR-6 | A `v*` tag without a successful `rc` tag on the same commit stops; with one, it waits for approval | | ☐ |
| FR-7 | rc.1 → rc.2 → final each install as an update; Settings shows version, build and environment | Needs phone check | ☐ |
| FR-8 | A key read that throws leaves the database file and the key in place | `database_key_store_test.dart`: "a failed key read keeps the database and the key", "the plugin never erases the key by itself after an error" | ☑ |
| FR-9 | A v12 database opened by v11 code is refused; its version and rows are unchanged | `schema_migration_test.dart`: "an older app refuses a newer database and changes nothing" | ☑ |
| FR-10 | The copy exists after a migration and is gone after 14 days and after "Burahin lahat" | Waiting for open question 1 | ⏸ |

## Edge cases
- [ ] An update installs while reminders are scheduled: they still ring
- [ ] Update from the current PROD version, not only a fresh install, keeps memories, reminders, PIN and chat
- [ ] The minified release build starts and reads a photo, speaks, listens and rings

## Error handling
- [x] Secure storage cannot be read: the Library stays locked and nothing crashes (`lock_service_test.dart`: "stays locked, without throwing, when the Keystore fails")
- [ ] The environment check fails: the startup error screen shows, and the database is never opened

## UI / accessibility
- [ ] The DEV banner covers no button at 1.4× text; STAGING and PROD have no banner
- [ ] Text from `StringsFil` only

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` · `flutter test` all pass
- [ ] Rehearsed on STAGING: a failed migration, a hotfix and a rejected approval ([RUNBOOK.md](RUNBOOK.md))
- [ ] `alalay-acceptance-check` skill run; user confirmed the phone checks
- [ ] PLAN/README.md index row set to **Done**
