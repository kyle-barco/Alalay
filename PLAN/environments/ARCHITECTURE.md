# Environments (DEV / STAGING / PROD): architecture

| | |
|---|---|
| **Last updated** | 2026-12-23 |

## Overview

```
 feature/* --PR--> main ----------> release/1.1 ---------> tag v1.1.0
                    |                 tag v1.1.0-rc.1        + human approval
                    v                    v                        v
 GitHub env:    [ dev ]             [ staging ]            [ production ]
 can be used by: main only           v*-rc.* tags           v* tags, reviewer
 holds:         dev Gemini key      staging key + keystore  prod key + keystore
                    |                    |                        |
 Google project: alalay-dev         alalay-staging          alalay-prod
                    v                    v                        v
 On the phone:  AlalAi Dev          AlalAi Staging          AlalAi
                own DB, key, PIN    own DB, key, PIN        own DB, key, PIN
                =========== OS sandbox: no app can open another's data ==========
```

| | DEV | STAGING | PROD |
|---|---|---|---|
| App ID / bundle ID | `com.alalayai.alalay.dev` | `com.alalayai.alalay.staging` | `com.alalayai.alalay` |
| Build | debug, or release with the debug key | release, staging key | release, prod key; debug variant off |
| In-app mark | corner banner | version label only | none |
| Data | invented | invented, upgraded in place | real, only on the phone |
| Built by | anyone | CI | CI, after approval |

## Components

| Layer | What | File | New / existing |
|---|---|---|---|
| Config | `AppEnvironment` (from Flutter's `appFlavor`) and `checkEnvironment` | `lib/config/app_environment.dart` | New |
| Startup | Runs the check before the database opens | `lib/main.dart` | Existing |
| Service | Secure storage that never erases itself (FR-8) | `lib/services/secure_storage.dart` | Existing |
| Database | `Schema.onDowngrade` (FR-9); copy before migration (FR-10) | `lib/services/database/` | Existing |
| Android | `productFlavors`, signing per flavor, `APP_ENV` check | `android/app/build.gradle.kts` | Existing |
| iOS | Schemes `dev`, `staging`, `prod` and 9 build configurations | `ios/Runner.xcodeproj`, `ios/Podfile` | Existing |
| CI | DEV delivery; staging and production releases | `.github/workflows/{ci,release}.yml` | Existing / new |

## The five barriers
1. **OS sandbox:** another app ID means another database, key, PIN and set of alarms.
2. **Access:** PROD secrets exist only in the GitHub `production` environment and two offline copies.
3. **Gradle:** fails when `APP_ENV` differs from the flavor or the signing key is missing.
4. **Startup:** the app checks its flavor, `APP_ENV` and key. The PROD key is recognised by its SHA-256
   in `config/prod_key.sha256`.
5. **CI:** reads the app ID, certificate and version code from the finished APK before sending it.

## Configuration

| Value | Where |
|---|---|
| Model, timeouts, caps | `AppConfig`, committed |
| `secrets.dev.json` | Each laptop, gitignored; replaces `secrets.json` |
| `secrets.staging.json`, `secrets.prod.json`, `android/key.{staging,prod}.properties` | Written by CI during the build |
| Keystores | GitHub environment + two offline copies held by two people |

A Gemini key inside an APK can be extracted. Each key is therefore limited to the Gemini API, with its
own quota and budget alert. Do not switch on Google's "Android apps" key restriction yet:
`HttpGeminiClient` does not send the headers it needs, so AI would stop working.

## Version codes
`major×1,000,000 + minor×10,000 + patch×100 + rc`; the final build uses 99. So 1.1.0-rc.2 is 1010002 and
1.1.0 is 1010099. DEV uses the CI run number. Do not use `--split-per-abi`: its offset breaks the order.

## Decisions
- 2026-12-23 (user): `main` + `release/*` + tags, not `develop`/`staging` branches. CI and the merge gate already work on `main`.
- 2026-12-23 (user): Firebase App Distribution delivers builds.
- One `main.dart`: separate entry points would be a second switch that can disagree with the flavor.
- `default-flavor: dev` in `pubspec.yaml`: a forgotten `--flavor` gives DEV. It lands together with the iOS schemes, because iOS builds fail without a `dev` scheme.
- PROD is rebuilt from the tested commit, not copied: app ID and key differ from STAGING.
- No remote feature flags: they need a server. Disabling the PROD Gemini key already switches online AI off; Lai then uses offline rules.
- FR-8 trade-off: if the Keystore is broken for good, the app now stays on the startup error instead of silently starting empty. The team must then help that user.
