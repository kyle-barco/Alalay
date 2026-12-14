# iOS support: AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending |
| **Current phase** | Phase 5 (Apple hardware) |
| **Last session** | 2026-12-14 |

## Context
AlalAi on iPhone and iPad. See [PRD.md](PRD.md), [ARCHITECTURE.md](ARCHITECTURE.md),
[IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md) ("iOS notes")
- Skills: `alalay-mvc`, `alalay-safety-and-voice`

## Progress
- **Done:** Phases 1–4 on Windows. `flutter analyze` adds no issues; `flutter test` 732 pass. The 9 failures were already on `main`: `lai_controller_test` and `paalala_screen_test` don't compile, `app_test` crashes the compiler, plus `settings_pages_test` ×4, `dark_theme_test`, `reminder_pattern_and_notification_test`.
- **Not verified:** any iOS compile or run. This machine is Windows.
- **Remaining:** Phase 5.

## Next recommended action
Push the branch and read the `build-ios` CI log. If it fails, likely suspects in order:
1. `-all_load` duplicate symbols: drop `-all_load` and keep `-ObjC`.
2. The SQLCipher / `sqlite3` native-asset clash: check the `PRAGMA cipher_version` log line.
3. SPM resolution of `google-mlkit-swiftpm`.

## Decisions
- 2026-12-14: paid Apple Developer Program → entitlements for Time Sensitive and the increased memory limit are included.
- 2026-12-14: iPad = universal app, centred ≤600 column (Android tablets too).
- 2026-12-14: `build-ios` is advisory, not in the merge gate, until it has passed once.
- 2026-12-14: permission rows are hidden only on iOS; the web dev lane still shows every row.
- 2026-12-14: no new packages; the lockfile is unchanged.

## Blockers and open questions
- Filipino speech recognition and voice availability on iOS (PRD open question 1).

## Known issues
- iOS has no custom vibration patterns for notifications; in-app vibration uses the `vibration` plugin (Core Haptics).
- iOS cannot show a full-screen alarm over the lock screen; reminders are time-sensitive banners.
- If the app is not opened for days, alarms past the soonest 60 are scheduled only on the next open.

## Files touched
`ios/**`, `.metadata`, `analysis_options.yaml`, `pubspec.yaml` (icons config), `lib/app.dart`,
`lib/config/theme.dart`, `lib/controllers/{paalala,setup}_controller.dart`,
`lib/services/{permission,notification,tts,speech,camera}_service.dart`,
`lib/services/secure_storage.dart`, `lib/services/database/app_database.dart`,
`lib/services/privacy/lock_service.dart`, `lib/views/widgets/content_column.dart`,
`lib/views/screens/setup/setup_steps.dart`, tests, `.github/workflows/ci.yml`,
`.github/ai-review/project_rules.md`, `CLAUDE.md`, `README.md`.

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
flutter build apk --debug
# Mac only:
bash ios/scripts/fetch_mlkit_bundle.sh && flutter build ios --simulator --debug --no-codesign
```
