# iOS support: AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending |
| **Current phase** | Phase 5 (Apple hardware) |
| **Last session** | 2026-12-22 |

## Context
AlalAi on iPhone and iPad. See [PRD.md](PRD.md), [ARCHITECTURE.md](ARCHITECTURE.md),
[IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md) ("iOS notes")
- Skills: `alalay-mvc`, `alalay-safety-and-voice`

## Progress
- **Done:** Phases 1–4 on Windows. The CI `build-ios` job passed twice on 2026-12-15 (runs 67 and 68): the simulator debug build compiles.
- **2026-12-22:** the test failures that were on `main` are fixed on `fix/ci-green`: `flutter analyze` clean, `flutter test` 822 pass, 5 skipped (live Gemini tests).
- **Not verified:** there is no record of the app being started on iOS, or of a device or release build being compiled.
- **Remaining:** Phase 5.

## Next recommended action
Read the `ios-smoke` run (`.github/workflows/ios-smoke.yml`) and open `first-screen.png` from its artifact. It must show Setup, not the startup error. If it fails, likely suspects in order:
1. Keychain error -34018: the simulator build is not signed to run locally.
2. `alalay.db` is not encrypted: another SQLite took over from SQLCipher (`sqlite3` native-asset clash).

Then add an unsigned release build for a real iPhone; `-all_load` duplicate symbols are the first suspect there.

## Decisions
- 2026-12-14: paid Apple Developer Program → entitlements for Time Sensitive and the increased memory limit are included. **Superseded 2026-12-22 (user): no paid membership and no budget.** The entitlements stay in the file; a test build signed with a free Apple account may need a version without them.
- 2026-12-22 (user): the iOS goal is the capstone demo. An iPhone can be borrowed sometimes; no Mac. No TestFlight.
- 2026-12-22 (user): check Filipino speech on an iPhone first, then the group picks a direction. No speech fallback is built before that.
- 2026-12-14: iPad = universal app, centred ≤600 column (Android tablets too).
- 2026-12-14: `build-ios` is advisory, not in the merge gate, until it has passed once.
- 2026-12-14: permission rows are hidden only on iOS; the web dev lane still shows every row.
- 2026-12-14: no new packages; the lockfile is unchanged.

## Blockers and open questions
- **Main risk:** Filipino speech on iOS (PRD open question 1). Apple's feature list (https://www.apple.com/ios/feature-availability/, read 2026-12-22, iOS 27) has Filipino for the keyboard but not under Dictation or VoiceOver / Read & Speak. For a language it does not support, Apple's recognizer may fall back to the keyboard's dictation language, so Lai could hear Filipino as English.

## Known issues
- Setup's speech test marks Filipino as working when any text comes back (`SetupController.testSpeech`), even if another language was recognized.
- `StringsFil.consentBody` says voice recognition is a Google service. On iOS it is Apple's. The text needs the adviser's agreement and a new `AppConfig.consentVersion`.
- `AppDatabase._checkEncrypted` only logs when the database is not encrypted; the app keeps going.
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
