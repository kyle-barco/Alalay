# Environments (DEV / STAGING / PROD): implementation plan

| | |
|---|---|
| **Status** | In Progress (Phase 1 only) |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 2 starts |
| **Last updated** | 2026-12-23 |

## Phase overview

| # | Phase | Status | Depends on | Req. |
|---|---|---|---|---|
| 0 | Accounts and settings (people, no code) | Not Started | none | FR-5, FR-6 |
| 1 | Data safety | In Progress (1.4 waits for a decision) | none | FR-8–FR-10 |
| 2 | Flavors | Not Started | PRD approval | FR-1–FR-4, FR-7 |
| 3 | DEV delivery | Not Started | 0, 2 | FR-7 |
| 4 | STAGING delivery | Not Started | 3 | FR-5, FR-7 |
| 5 | First PROD release | Not Started | 4 | FR-6 |

---

## Phase 0: Accounts and settings
- [ ] 0.1 Confirm the repository is public (PRD open question 5)
- [ ] 0.2 Rulesets for `main`, `release/**` and `v*` tags
- [ ] 0.3 GitHub environments `dev`, `staging`, `production`. Production: two reviewers, no self-approval, no admin bypass
- [ ] 0.4 Google projects `alalay-dev`, `alalay-staging`, `alalay-prod`: Gemini key, quota, budget alert, App Distribution app
- [ ] 0.5 Staging and prod keystores; two offline copies of prod; test that a copy opens
- [ ] 0.6 Decide the Android developer registration type (PRD open question 3)

## Phase 1: Data safety
**Files:** `lib/services/secure_storage.dart`, `lib/services/database/{schema,app_database}.dart`,
`lib/services/privacy/lock_service.dart` and their tests

- [x] 1.1 `resetOnError: false`, so a failed read throws instead of erasing the key (FR-8)
- [x] 1.2 `Schema.onDowngrade` refuses a newer database (FR-9)
- [x] 1.3 `LockService` stays locked, without throwing, when secure storage fails
- [ ] 1.4 Copy before migrating (FR-10). **Blocked:** PRD open question 1
- [ ] 1.5 Phone check: an update over the previous build keeps the data and the PIN

## Phase 2: Flavors
One PR, because `default-flavor` breaks iOS builds that have no `dev` scheme.

- [ ] 2.1 iOS configurations and schemes, made with an `xcodeproj` script on a CI Mac; `Podfile`; `Info.plist` name
- [ ] 2.2 `AppEnvironment` + `checkEnvironment` + tests; call it first in `main.dart`
- [ ] 2.3 Android flavors, signing per flavor, no debug fallback for staging/prod, `prodDebug` and `prodProfile` off, `APP_ENV` check
- [ ] 2.4 Names, icons, DEV banner, version label from `appBuildName` / `appBuildNumber`
- [ ] 2.5 `default-flavor: dev`, `secrets.example.json`, `.gitignore`, `.vscode/launch.json`, CI commands, `simulator_smoke.sh`
- [ ] 2.6 Docs and skills that name the app ID or `secrets.json`: `CLAUDE.md`, `README.md`, `.github/ai-review/`, `verify-alalay`, `alalay-ai-diagnose`, `alalay-android-build-fix`

**Outcome:** three apps on one phone. Team phones uninstall the old app once.

## Phase 3: DEV delivery
- [ ] 3.1 `dev-release` job on `main`: minified DEV APK to App Distribution, never a GitHub artifact
- [ ] 3.2 CI and AI review also run for `release/**`
- [ ] 3.3 `protected_paths.txt`: add `lib/services/secure_storage.dart`, `lib/config/app_environment.dart`, `config/**`, `ios/**`, `proguard-rules.pro`, `res/xml/**`

**Outcome:** a merge to `main` reaches a team phone.

## Phase 4: STAGING delivery
- [ ] 4.1 `release.yml` for `v*-rc.*` tags; `write_build_secrets.sh`; `verify_apk.sh`
- [ ] 4.2 `integration_test/smoke_test.dart`: Setup → save a memory → restart → still there
- [ ] 4.3 `QA_CHECKLIST.md`

**Outcome:** rc.1 installs next to DEV, and rc.1 → rc.2 keeps the data.

## Phase 5: First PROD release
- [ ] 5.1 `release.yml` for `v*` tags: same commit as a passed rc, approval, canary group first
- [ ] 5.2 Freeze a test database at the released schema; `schema_migration_test.dart` upgrades it
- [ ] 5.3 Rehearse a failed migration, a hotfix and a rejected approval

**Outcome:** the first senior can install AlalAi.
