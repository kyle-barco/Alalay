# CLAUDE.md — Alalay

Alalay is a voice-first memory-support assistant for Filipino seniors. All data is local and encrypted. There are no user accounts and no server-side state.

**Platform**: Android (minSdk 30) and iOS 15+ (iPhone and iPad; `ios/`, plan in `PLAN/ios-support/`). iOS builds need a Mac; CI's `build-ios` job builds it unsigned. Web scaffold exists but is not developed.  
**Language**: UI and TTS in Filipino (Tagalog). Code and comments in English.  
**SDK constraint**: Dart `^3.13.7`, Flutter 3.x.

---

## Architecture

```
main.dart → app.dart (DI root)
  Services (stateless, Provider<T>)
    ↓
  Repositories (SQL access, Provider<T>)
    ↓
  Controllers (ChangeNotifier, ChangeNotifierProvider<T>)
    ↓
  Views (screens + widgets, context.watch / context.read)
```

Strict layer rules (enforced by `test/architecture/mvc_imports_test.dart`):
- **Models**: plain Dart only. No Flutter, no service, no controller imports.
- **Services**: may import models and other services. No controller, no view, no repository imports.
- **Repositories**: import models, `AppDatabase`, `Clock` and pure `services/nlp/` helpers. No controller or view imports.
- **Controllers**: import models, services, repositories, and other controllers where needed (`SettingsController`, `PaalalaController`). No view imports.

`test/architecture/mvc_imports_test.dart` enforces: models ↛ services/repositories/controllers/views; services ↛ repositories/controllers/views; repositories ↛ controllers/views; controllers ↛ views/widgets; views ↛ services/repositories/sqflite; SQL only in `repositories/` and `services/database/`.

This is the MVVM + Repository pattern: controllers are the ViewModels, repositories the single source of truth. There is no separate use-case layer; add one only when logic is reused by two or more controllers.
- **Views**: import controllers, models, widgets, theme, strings. No repository or service imports.

**Never put business logic in views.** Views read state from controllers via `context.watch<T>()` and call controller methods via `context.read<T>()`. All decisions happen in controllers.

---

## Folder structure

```
lib/
  main.dart               — startup: open DB, load settings, run app
  app.dart                — MultiProvider root; all DI wiring lives here
  config/
    app_config.dart       — AppConfig (Gemini model, timeouts, rate caps)
    theme.dart            — AlalayTheme (all design tokens)
  controllers/            — one file per screen/feature; all extend ChangeNotifier
    spoken_reply_mixin.dart — SpokenReplyMixin: say(), caption, isSpeaking
  models/                 — plain Dart value objects; no Flutter deps
  repositories/           — SQL queries; one file per entity
  routes/app_routes.dart  — named routes + GlobalKey<NavigatorState>
  services/
    database/             — AppDatabase (SQLCipher), schema.dart
    nlp/                  — offline intent parser, date parser, safety rules
    privacy/lock_service.dart
    *.dart                — camera, OCR, TTS, speech, feedback, permission, call, clock
  utils/
    logger.dart
    reply_templates.dart  — ALL spoken Filipino TTS strings (static constants/methods)
    strings_fil.dart      — ALL UI text strings (labels, buttons, titles)
  views/
    screens/              — one sub-folder per screen (e.g. screens/home/home_screen.dart)
    widgets/              — shared widgets
```

New files go in the matching layer folder. New screens get their own subfolder under `views/screens/`.

---

## Coding standards

**Files**: `snake_case.dart`. **Classes**: `PascalCase`. **Private members**: `_camelCase`.

### Models (`lib/models/`)
Every model must have:
- `validate()` — throws `ValidationException` on bad data
- `copyWith()` — immutable updates
- `toMap()` / `fromMap(Map<String, dynamic>)` — use `DbCodec` for dates and booleans
- Enums defined in the same file as the model that owns them

```dart
// DbCodec helpers (from validation_exception.dart):
DbCodec.toMs(DateTime?)   // DateTime? → int?
DbCodec.fromMs(int?)      // int? → DateTime?
DbCodec.toBool(int?)      // 0/1 → bool
DbCodec.fromBool(bool)    // bool → 0/1
```

**NEVER store doses.** `dosePattern` (from `validation_exception.dart`) is enforced across medicine, reminder, memory, and controller code. This is a deliberate safety constraint — do not add dose fields anywhere.

### Controllers (`lib/controllers/`)
- Extend `ChangeNotifier`.
- Use `SpokenReplyMixin` for any controller that speaks to the user.
- Use `safeNotify()` (from `SpokenReplyMixin`) instead of `notifyListeners()` after async gaps to guard against disposed controllers.
- Never call `tts.speak()` directly — always use `say(text, {pattern})` from the mixin.
- Never call `setState()` — only `notifyListeners()` / `safeNotify()`.
- Use `Clock` (injected) instead of `DateTime.now()` directly for testability.

```dart
// Controller wiring in app.dart:
ChangeNotifierProvider(create: (c) => MyController(c.read<MyService>(), ...))
```

### Services (`lib/services/`)
New services must have an abstract class and a concrete implementation:
```dart
abstract class MyService { ... }
class ConcreteMyService implements MyService { ... }
```
Already split: `Clock`, `NotificationService`, `PermissionService`, `SpeechService`, `TtsService`, `ClipPlayer`, `AiService`, `GeminiClient`, `LocalLlmService`. Still concrete-only (tests subclass them): `CallService`, `CameraService`, `FeedbackService`, `OcrService`, `LockService`; split them when next touched. Pure-logic classes in `services/nlp/` stay concrete.
Test fakes extend or implement the service directly — do **not** use `mocktail` for services (see `test/helpers/fakes.dart`).

**Voice**: `TtsService` in the app is `RecordedVoiceTtsService` (`lib/services/voice/`). It plays recordings from `assets/voice/` when `assets/voice/manifest.json` covers the whole sentence, and otherwise uses the phone voice (`FlutterTtsService`). A changed spoken text also needs its line in `PLAN/custom-voice/RECORDING_SCRIPT.md` changed and recorded again; `test/utils/recording_script_test.dart` checks this. Plan: `PLAN/custom-voice/`.

### Views (`lib/views/`)
- Read reactive state with `context.watch<T>()` or `context.select<T, R>()`.
- Trigger actions with `context.read<T>().method()` (inside callbacks/handlers only — never inside `build()`).
- Never instantiate controllers, services, or repositories inside a widget.

---

## Design system

**All design tokens live in `lib/config/theme.dart`.** Never hardcode colors, sizes, border radii, or padding in widget code. Colours that change between light and dark are in the `AlalayColors` theme extension: read them with `context.colors.<name>` (e.g. `context.colors.ink`). Theme-independent constants (accent, `onAccent`, brand Ink/Gold/Paper, sizes) stay on `AlalayTheme`. Text and icons on a yellow `AlalayTheme.accent` fill use `AlalayTheme.onAccent` in both themes (or wrap in `LightSurface`).

Key constants:
```dart
AlalayTheme.minButtonHeight  // 64 — all tappable targets
AlalayTheme.gutter           // 20 — screen horizontal padding
AlalayTheme.accent           // 0xFFFFCE3F (yellow main action, both themes)
AlalayTheme.onAccent         // 0xFF1F1914 (ink on yellow, both themes)
AlalayTheme.brandInk / brandGold / brandPaper  // logo, icons, splash only
context.colors.ink / .background / .card / .confirm / .danger  // themed
```

Text styles come from `AlalayTheme.textTheme` (Poppins, bundled in `assets/fonts`; sizes measured from the design refs). The app applies a global `textScaler` from `SettingsController.textScale` (default 1.0×, valid range 0.85–2.2×; Setup and Settings offer three sizes, `AppSettings.textPresets` = 0.85 / 1.0 / 1.4; older saved sizes show as the nearest step) — all layout must handle large text without overflow.

**All UI strings live in `StringsFil` (`lib/utils/strings_fil.dart`).** Never hardcode Filipino labels inline.  
**All TTS/spoken strings live in `ReplyTemplates` (`lib/utils/reply_templates.dart`).** Never hardcode spoken text inline.

### Shared widgets

| Widget | Use for |
|---|---|
| `BigActionButton` | Primary actions; full-width, 140px default height, 48px icon |
| `ConfirmCard` | Inline yes/no confirmation (embedded in scroll) |
| `PinnedConfirm` | Yes/no pinned above scroll |
| `StackedAnswers` | Oo / Hindi stacked full width inside the chat (Lai) |
| `ListCard`, `ListRow`, `TagPill`, `PillChip`, `PillSegments` | Beige cards, flat rows with divider, status pills, filter chips, 3-way pickers |
| `CaptionView` | Last spoken text as one tappable card: tap = slower / stop / again (`captionAction`, `tapCaption` from `SpokenReplyMixin`); the dark alarm variant keeps Ulitin/Mas mabagal pills |
| `LaiBubbleOverlay` | App-wide layer (in `MaterialApp.builder`): Lai's floating message, the listening card, the urgent sheet and "buksan ang ..." requests. Driven by `AssistantBubbleController`; a screen that shows its own caption overrides `captionInline` |
| `ListeningCard` | Small centred card while Lai listens (heard text, Tapos na, Kanselahin) |
| `HighlightedText` | OCR document display with per-word TTS highlighting |
| `LockGate` | PIN + fingerprint unlock UI |
| `AlalayIcon` | Outline icons copied from the design SVGs (`AlalayGlyph.*`); use instead of Material `Icons` |
| `AlalayLogo` | Brand mark / `.wordmark` (Baloo 2 logo font, decorative) |
| `MicBar` | Pinned "Pindutin para magsalita" bar |
| `UrgentAlertSheet` | Modal sheet for urgent/emergency situations |

Always use `Semantics` wrappers on interactive widgets (see `BigActionButton` and `CaptionView` for examples).

---

## State management

Provider package only. No Bloc, Riverpod, GetX, or streams as state carriers.

```
Provider<T>               — stateless singletons (services, repositories)
ChangeNotifierProvider<T> — stateful controllers
```

All providers are wired in `app.dart`. Do not add `Provider` calls inside screens.

---

## Navigation

Named routes, no GoRouter. All routes defined in `AppRoutes` (`lib/routes/app_routes.dart`).

```
/setup      → SetupScreen   (first launch, setupDone=false; 5 numbered steps: permissions, text size, voice, downloads, consent)
/setup-task → SetupTaskScreen (SetupTask argument; opened from the Home "Ihanda ang AlalAi" card: medicines, family, practice time, phone lock)
/           → MainShell     (5-tab IndexedStack)
/basahin    → BasahinScreen (optional BasahinStart argument: Lai's + button opens it for a photo and gets the ScannedDocument back; "Buksan sa Basahin" shows a document)
/paalala    → PaalalaScreen (optional int reminder-id route argument; used by notification taps)
/sanayin    → SanayinScreen
/pamilya    → PamilyaScreen (saved contact + urgent-alert switch; no pairing yet)
/settings   → SettingsScreen (opened from Profile)
/kasaysayan → KasaysayanScreen (reminder history; opened from the Paalala list)
/lai-history → LaiHistoryRoute (side panel of Lai's chats; circle reveal from ☰ on the Lai page, which passes the ☰ centre as an Offset argument)
/memory-edit → MemoryEditScreen (Memory argument; opened from a Library row)
/researcher → ComingSoonScreen (Sprint 2)
```

Use `AppRoutes.navigatorKey` for notification-tap navigation outside the widget tree. `AppRoutes.initialRoute(setupDone: bool)` determines entry point at startup.

---

## Database

SQLCipher-encrypted SQLite (`sqflite_sqlcipher`). Single DB file (iOS: excluded from backups through the `excludeFromBackup` method in `ios/Runner/AppDelegate.swift`). Schema v11 (12 tables; v5 adds `settings.senior_name`, v6 adds `settings.theme_mode`, v7 adds `chat_messages`, v8 adds `settings.setup_tasks_done`, v9 adds `chat_sessions` and `chat_messages.session_id`, v10 adds `chat_messages.notice` and merges Abiso into the Lai chats, v11 adds `chat_sessions.pinned` and `archived`). DB encryption key: 32 random bytes in Android Keystore (iOS Keychain, this device only) under `alalay_db_key_v1`. Secure storage is always `alalaySecureStorage` (`lib/services/secure_storage.dart`), with `resetOnError: false`: a failed read must throw, never erase the key, because without its key the database is deleted. A fresh install (no DB file) clears what an earlier install left in it.

Tables: `settings` (singleton), `family_link` (singleton), `memories`, `medicines`, `reminders`, `reminder_responses`, `practice_items`, `practice_logs`, `family_messages`, `ai_interactions`, `chat_messages` (Lai chat; `notice` = 1 for what Lai said on another screen, shown with an Abiso tag; newest 100 per session, doses blanked), `chat_sessions` (Lai history: newest 30 unpinned kept, pinned never pruned; renamed, pinned or archived from the panel's ⋯ menu).

Rules:
- Dates stored as `INTEGER` (milliseconds epoch). Booleans as `0`/`1`. Use `DbCodec`.
- Always call `model.validate()` before `_db.insert()` or `_db.update()`.
- Do not add columns without updating `Schema` and incrementing `_version`.
- Do not add a dose column to any table. Doses are never stored.
- `Schema.onDowngrade` refuses a database from a newer app. Never remove it, and never "roll back" a phone to an older build: release a higher version instead.
- `SettingsRepository.eraseAllData()` deletes all rows in dependency order — do not add orphan-safe shortcuts.

---

## Privacy and security rules

1. **No accounts, no network auth.** The app never transmits PII for authentication.
2. **Name masking**: `GeminiAiService` replaces user names with `[PANGALAN]` before any Gemini call and restores them in the answer, and sends nothing when online AI is off. Callers pass raw text; never call Gemini around it.
3. **Media lifecycle**: Delete captured photos immediately after OCR (even on failure). No audio files are ever persisted.
4. **Lock scope**: Library and Pamilya tabs may be PIN/biometric-locked. **Home, Lai, and reminders must never be locked** — blocking medication alerts is a safety violation.
5. **DB key**: Stored in Android Keystore / iOS Keychain via `alalaySecureStorage`. Never log or expose the key.
6. **PIN storage**: Under key `alalai_lock_pin_v1` in Keystore / Keychain. Must match `^\d{4}$`. Never store in plaintext.
7. **`CALL_PHONE` permission is not held.** `CallService` opens a `tel:` URI in the dialer only. Never dial programmatically.

---

## Gemini (REST, developer API key)

Lai and Basahin call the Gemini REST API through `HttpGeminiClient` (`lib/services/ai/gemini_client.dart`, `dart:io` only) wrapped by `GeminiAiService`. There is no Firebase in the project.

- **Key**: `AppConfig.geminiApiKey` = `String.fromEnvironment('GEMINI_API_KEY')`. Put it in `secrets.json` (gitignored; copy `secrets.example.json`) and run `flutter run --dart-define-from-file=secrets.json`. Never hardcode, log or commit the key. It is sent only in the `x-goog-api-key` header.
- **No key** (CI, tests, a plain `flutter run`): `main.dart` uses `NullAiService`, and Lai and Basahin run on offline rules only.
- A key inside an APK can be extracted. Restrict it to the Generative Language API with a quota. Firebase AI Logic + App Check is the hardening path before a public release.
- Every AI method returns null on failure, timeout or the daily cap; controllers then use offline rules. `AiService.reachable()` (2 s DNS check) decides online/offline per message.

**Offline model (on-device Gemma)**: `LocalLlmService` (`lib/services/ai/local_llm_service.dart`, engine `edge_ai_engine.dart` over `flutter_edge_ai` + `flutter_edge_ai_litertlm`) answers everyday questions when Gemini cannot (offline, failed, or online AI switched off). Safety, save, recall and reminders never use it. The model file is downloaded once from `AppConfig.localModelUrl` (secrets.json: `LOCAL_MODEL_URL`, `LOCAL_MODEL_SHA256`, `LOCAL_MODEL_BYTES`) and checked with SHA-256; no URL or checksum means the Settings row is hidden and `NullLocalLlmService` is used. Needs Android 11+ (minSdk 30) and arm64. Plan: `PLAN/offline-lai/`.

Gemini config: `AppConfig.geminiModel`, `AppConfig.aiTimeout`, `AppConfig.dailyAiRequestCap`, `AppConfig.aiTemperature`, `AppConfig.chatContextTurns`, `AppConfig.chatHistoryLimit` (all in `lib/config/app_config.dart`). Bump `AppConfig.promptVersion` when `prompts.dart` changes.

---

## Testing

Test structure mirrors `lib/`:
```
test/
  architecture/mvc_imports_test.dart  — enforces layer import rules
  controllers/
  models/
  repositories/
  services/nlp/
  views/
  utils/
  helpers/
    fakes.dart         — FakeTts, FakeSpeech, FakeFeedback, FakePermissions, FakeOcr, FakeCamera, FakeLock, FakeCalls, FakeNotifications
    pump_app.dart      — pumpAlalay(tester, {database, settings, devices})
    test_database.dart
```

Rules:
- **Fakes**: extend the abstract service class directly. Do not use `mocktail` for services.
- **Clock**: use `FixedClock(DateTime(2026, 11, 23, 10))` from `pump_app.dart` — never `DateTime.now()` in tests.
- **Screen size**: default 360×740 in `pumpAlalay`.
- **DB**: use the test database helper, not production `AppDatabase`.
- **Architecture test**: run `flutter test test/architecture/` after any import or file-move change.

New non-trivial logic (a branch, a parser, a state machine) must have at least one test or a self-check assertion.

---

## Common commands

Run and build with `--dart-define-from-file=secrets.json`. Without it the build has no Gemini key or offline-model URL, and Lai answers with offline rules only (`NullAiService`). Debug Lai AI failures with the `alalay-ai-diagnose` skill.

```bash
# Run on connected Android device
flutter run --dart-define-from-file=secrets.json

# Run all tests
flutter test

# Run architecture tests only
flutter test test/architecture/

# Format
dart format lib/ test/

# Analyze
flutter analyze

# Build APK (debug)
flutter build apk --debug --dart-define-from-file=secrets.json

# Build APK (release)
flutter build apk --release --dart-define-from-file=secrets.json

# iOS (Mac only; README "iPhone and iPad")
bash ios/scripts/fetch_mlkit_bundle.sh
flutter build ios --simulator --debug --no-codesign
flutter build ipa --release --dart-define-from-file=secrets.json
```

### iOS notes
- Plugins come through Swift Package Manager; `ios/Podfile` only carries the CocoaPods-only ones (`sqflite_sqlcipher`, `flutter_tts`). Keep `platform :ios, '15.0'`.
- Platform branches live in services only (`PermissionService.appliesHere`, `NotificationService.maxPending`, TTS audio session). Controllers stay platform-free.
- iOS keeps at most 64 pending notifications: `PaalalaController.sync` schedules the soonest `maxPending`. Never schedule alarms elsewhere.
- New usage-description keys go in `ios/Runner/Info.plist` in Filipino; permission_handler compiles in only the permissions that have one.

---

## Dependencies

Do not add a dependency for functionality already covered by an installed package or the Dart/Flutter SDK. Current installs cover: encrypted SQLite, Provider, TTS, audio playback (`just_audio`), STT, camera, OCR, local notifications, secure storage, biometrics, permissions, vibration, URL launching, and internationalization. Gemini is called over `dart:io` HTTP (no SDK package).

Before adding any package:
1. Search `pubspec.yaml` for existing coverage.
2. Confirm the package supports Android API 29+ and iOS 15.
3. Prefer packages already in the project.
4. Dev only: `flutter_lints`, `sqflite_common_ffi`, integration test runner.

---

## Git workflow

Branch off `main`. Commit with `flutter analyze` and `flutter test` passing. Use conventional commits (`feat:`, `fix:`, `refactor:`, etc.).

Every PR into `main` runs CI (`dart format --set-exit-if-changed`, analyze, tests, debug APK build) and an AI review, and may be auto-merged when all of it passes. PRs touching `.github/ai-review/protected_paths.txt` paths (DB, lock, AI layer, manifest, Gradle, pubspec, workflows) always need a human merge. See [.github/ai-review/README.md](.github/ai-review/README.md). Keep `.github/ai-review/project_rules.md` in step with the rules in this file.

Do not commit:
- `local.properties` (contains SDK path)
- `google-services.json` (not present yet — add to `.gitignore` before creating it)
- Any file containing a DB key or PIN

---

## AI agent workflow

Before editing any file:
1. Read the files directly involved in the change.
2. Grep for callers of any class/method being modified.
3. Check the architecture test if adding imports across layers.

Before implementing a new feature:
1. Identify the layer: model → repository → service → controller → view.
2. Check `app.dart` for how existing DI is wired; follow the same pattern.
3. Check `AlalayTheme`, `StringsFil`, `ReplyTemplates` for existing tokens/strings before defining new ones.

Visual check: `flutter test test/visual --dart-define=RENDER_OUT=<dir>` renders screens at 390×844 for comparison with `assets/design-reference/png/Light/` (opt-in; see `PLAN/ui-redesign/`).

After implementing:
1. Run `flutter analyze` and `flutter test`.
2. Confirm no inline colors, hardcoded strings, or `DateTime.now()` calls.
3. Confirm no business logic was added to a view widget.

---

## Feature planning

Every feature is planned in `PLAN/` before it is built. **Read [PLAN/README.md](PLAN/README.md) before starting or resuming any feature**: it holds the feature index, document tiers, templates and the 9-step workflow.

- **Pick the tier.** S (small fix) = no folder, at most a dated `PLAN/YYYY-MM-DD-<slug>.md`. M = `PRD.md`, `IMPLEMENTATION_PLAN.md`, `ACCEPTANCE_CRITERIA.md`, `AI_HANDOFF.md` in `PLAN/<feature>/`. L = M + `ARCHITECTURE.md`. Add `DATA_MODEL.md` for any schema or API change. Copy from `PLAN/_templates/`.
- **Resuming?** Read `PLAN/<feature>/AI_HANDOFF.md` first.
- **No M/L feature code** until the user has approved its `PRD.md` and `ACCEPTANCE_CRITERIA.md` (status **Approved**).
- **Requirements cite PRD IDs** from `.claude/skills/alalay-acceptance-check/references/prd-requirements.md`. Never invent one: unconfirmed items are written `ASSUMPTION:` or listed as open questions.
- **Before ending a session:** tick verified tasks in `IMPLEMENTATION_PLAN.md`, update `AI_HANDOFF.md`, and update the status row in `PLAN/README.md`.
- **Finishing a feature:** run the `alalay-acceptance-check` skill, then stop for the user's phone check.

---

## Sprint 2 stubs

Do not implement these without a feature plan (see [PLAN/README.md](PLAN/README.md)):
- `/researcher` — routed to `ComingSoonScreen` (no dedicated screen class yet). Pairing and sharing with a family app (the Fam*, PairCode and UrgentSeen/Sent refs) need a server and are not built. Researcher is meant to unlock via 7 taps on the version label in `ProfileController`.
- `FeaturesScreen` (`/features`) is a launcher tab with buttons into Basahin/Paalala/Sanayin/Pamilya, not a stub.

Paalala (reminders, `NotificationService`, notification-tap routing via `AppRoutes.navigatorKey`) is built; see `PLAN/paalala/AI_HANDOFF.md`. Lai (chat, online Gemini + offline rules, saved history) is built; see `PLAN/lai/AI_HANDOFF.md`.

---

## Feature checklist (follow for every new feature)

1. Plan in `PLAN/` (tier S/M/L). 2. Model (`validate/copyWith/toMap/fromMap`), bump `Schema.version` if tables change. 3. Repository. 4. Service (abstract + impl) only if a platform API is needed; add a fake in `test/helpers/fakes.dart`. 5. Controller (`SpokenReplyMixin`, `safeNotify()`, injected `Clock`); catch repository/service failures and answer with a `ReplyTemplates` string — never let an `await` throw into the UI. 6. Strings in `StringsFil` / `ReplyTemplates`; sizes and colors in `AlalayTheme`. 7. Screen under `views/screens/<feature>/` using `context.watch/read` only. 8. Wire providers and the route in `app.dart` / `AppRoutes`. 9. Tests: model, controller (fakes), screen at 360×740 and 2.2× text, then `flutter test test/architecture/`.

## Architectural debt (known, not yet fixed)

- `BasahinController` (~600 lines, 15 deps) holds too much. Split when next changed. (`SetupController` was split into `SetupController` + `SetupTaskController` in `PLAN/setup-split/`.)
- Pending-confirm flow is hand-built in Basahin, Library and Setup controllers.
- `SettingsController`, `HomeController`, `ShellController` call `notifyListeners()` after awaits instead of `safeNotify()`.
- Home/Library controllers do not catch repository I/O errors.
- ~120 hardcoded paddings/sizes in views should move to `AlalayTheme`.

---

## Known issues

- **Gemini key in the APK**: the developer key is compiled in when `--dart-define-from-file=secrets.json` is used and can be extracted. Restrict it in Google Cloud and move to Firebase AI Logic + App Check before a public release.

## graphify

This project has a knowledge graph at graphify-out/ with god nodes, community structure, and cross-file relationships.

Rules:
- When graphify-out/graph.json exists, run `graphify query "<question>"` before your first grep, search or source-file read for a codebase question, and put this rule in every subagent prompt that explores code. Read raw files only for lines the graph or an earlier read already located. Use `graphify path "<A>" "<B>"` for relationships and `graphify explain "<concept>"` for focused concepts. When the answer is under a Markdown heading, `graphify section "<heading>"` prints that section's text, so the .md need not be opened. These return a scoped subgraph, usually much smaller than GRAPH_REPORT.md or raw grep output.
- If graphify-out/wiki/index.md exists, use it for broad navigation instead of raw source browsing.
- Read graphify-out/GRAPH_REPORT.md only for broad architecture review or when query/path/explain do not surface enough context.
- After modifying code, run `graphify update .` to keep the graph current (AST-only, no API cost).
- A git post-commit hook (`graphify hook install`, once per clone) rebuilds the graph from changed code files after every commit. Doc changes still need `/graphify --update`.
- A committed graphify-out/graph.json is rewritten whole on every build, so a large diff to it in a pull request is expected. Do not flag it as churn or suggest skipping the graph rebuild or its hooks.
