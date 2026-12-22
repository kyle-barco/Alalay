# iOS support: implementation plan

| | |
|---|---|
| **Status** | Built, check pending (iOS build in CI and iPhone check open) |
| **Branch** | `feat/ios-support` |

## Phase 1: iOS project
- [x] 1.1 `flutter create --platforms=ios` (bundle `com.alalayai.alalay`, iOS 15.0, universal)
- [x] 1.2 Info.plist usage strings (Filipino), `tel` scheme, display name AlalAi
- [x] 1.3 Entitlements + `CODE_SIGN_ENTITLEMENTS`; `OTHER_LDFLAGS -ObjC -all_load`
- [x] 1.4 AppDelegate: notification delegate, `system` channel `excludeFromBackup`
- [x] 1.5 Podfile (iOS 15, static, permission macros) and Pods xcconfig includes
- [x] 1.6 ML Kit bundle script (SHA-256 pinned) + build phase; `ios/MLKit/` ignored
- [x] 1.7 iOS app icons (`flutter_launcher_icons`, alpha removed)

## Phase 2: services and controllers
- [x] 2.1 `PermissionService.appliesHere`; iOS mic + speech; Setup `shownPermissions`
- [x] 2.2 Notifications: Darwin init/details, time-sensitive, `canScheduleExact` true, `maxPending` 60
- [x] 2.3 Paalala `keepSoonest` under `maxPending`
- [x] 2.4 TTS iOS audio session; no `isLanguageInstalled` on iOS
- [x] 2.5 Speech error-code mapping for iOS
- [x] 2.6 Camera BGRA luma
- [x] 2.7 `alalaySecureStorage`; `DatabaseKeyStore.keyFor`; cipher check; backup exclusion
- [x] 2.8 iPad `ContentColumn` (`AlalayTheme.maxContentWidth`)

## Phase 3: tests
- [x] permission, setup, paalala, speech, tts, camera, key store, tablet layout tests

## Phase 4: CI and docs
- [x] `build-ios` job in `.github/workflows/ci.yml`
- [x] CLAUDE.md, project_rules.md, README

## Phase 5: verification on Apple hardware (open)
- [x] CI `build-ios` green (2026-12-15, runs 67 and 68)
- [ ] CI `ios-smoke` green: the app starts on a simulator, `alalay.db` is encrypted, the screenshot shows Setup
- [ ] CI builds an unsigned release app for a real iPhone
- [ ] iPhone: is Filipino offered for dictation and for spoken voices? Then the group decides on speech
- [ ] iPhone run: AC-3, AC-4, AC-6–AC-10, AC-12
- [ ] After `build-ios` is green, add it to `REQUIRED_CHECKS` in `.github/scripts/ai-review/merge-gate.mjs`
