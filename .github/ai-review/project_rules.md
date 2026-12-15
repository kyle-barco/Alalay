Alalay: a voice-first memory-support app for Android (minSdk 30) and iOS 15+ (Flutter, Dart 3.13) for Filipino seniors. UI and speech are Filipino; code and comments English. All data is local in an encrypted SQLite DB. No accounts, no server state. Source of truth for these rules: CLAUDE.md.

## Layers (MVVM + Repository, Provider only)

- `lib/models/`: plain Dart. No Flutter, service, repository or controller imports. Every model has `validate()` (throws `ValidationException`), `copyWith()`, `toMap()`/`fromMap()` using `DbCodec` for dates (ms epoch ints) and bools (0/1).
- `lib/services/`: may import models and other services only. New services need an abstract class plus a `Concrete…` implementation. Pure helpers in `services/nlp/` stay concrete.
- `lib/repositories/`: SQL lives only here and in `services/database/`. Imports models, `AppDatabase`, `Clock`, `services/nlp/` helpers. Call `model.validate()` before every insert/update.
- `lib/controllers/`: `ChangeNotifier`. May import models, services, repositories, `SettingsController`/`PaalalaController`. No view imports. Controllers that speak use `SpokenReplyMixin`: speak via `say(text, {pattern})`, never `tts.speak()`; call `safeNotify()` (not `notifyListeners()`) after any `await`; never `setState()`. Use the injected `Clock`, never `DateTime.now()`. Catch repository/service failures and answer with a `ReplyTemplates` string; an `await` must never throw into the UI.
- `lib/views/`: screens and widgets. Read state with `context.watch/select`; call actions with `context.read<T>()` only inside callbacks, never in `build()`. No business logic, no service/repository/sqflite imports, never instantiate controllers/services/repositories in widgets.
- All DI wiring in `lib/app.dart` (`Provider` for services/repositories, `ChangeNotifierProvider` for controllers). No `Provider` calls inside screens. No Bloc/Riverpod/GetX/streams as state.
- Routes are named, defined in `lib/routes/app_routes.dart`; `AppRoutes.navigatorKey` for navigation from notifications.

## Design and text

- Colors, sizes, radii, paddings come from `AlalayTheme` (`lib/config/theme.dart`). Tap targets ≥ `AlalayTheme.minButtonHeight` (64).
- UI text only in `StringsFil` (`lib/utils/strings_fil.dart`); spoken text only in `ReplyTemplates` (`lib/utils/reply_templates.dart`). No inline Filipino strings.
- Layout must survive text scale up to 2.2× without overflow. Interactive widgets need `Semantics`.

## Safety and privacy (violations are HIGH or CRITICAL)

- NEVER store medicine doses: no dose field, column or parsing anywhere (`dosePattern` guard in `validation_exception.dart`).
- Home, Lai and reminders must never be behind the PIN/biometric lock; only Library and Pamilya may be locked. Anything that can stop or hide a medication reminder is CRITICAL.
- Replace the senior's and family names with `[PANGALANn]` tokens (`NameMask`, names-to-mask setting) before any Gemini/AI call. This lives inside `GeminiAiService`: controllers pass raw text and must not mask themselves or call Gemini another way. AI calls are text-only and fall back to offline rules on failure/timeout.
- Delete captured photos right after OCR, also on failure. Never persist audio.
- DB key and PIN live only in secure storage via `flutter_secure_storage` (Android Keystore; iOS Keychain through `alalaySecureStorage`, this device only); never log, print or store them in plaintext. PIN must match `^\d{4}$`.
- iOS keeps at most 64 pending notifications: schedule alarms through `PaalalaController.sync`, which honours `NotificationService.maxPending`.
- No `CALL_PHONE` permission; `CallService` only opens a `tel:` URI in the dialer.
- Gemini is called over REST with a developer key from `--dart-define-from-file=secrets.json` (`AppConfig.geminiApiKey`). The key must never be hardcoded, logged, put in a URL or committed (`secrets.json` is gitignored). No Firebase in the project.
- Adding a DB column requires updating `Schema` and bumping the version with a migration. `SettingsRepository.eraseAllData()` deletes rows in dependency order; no shortcuts.

## Tests

- Tests mirror `lib/`. Service fakes extend/implement the abstract service (`test/helpers/fakes.dart`); no `mocktail` for services. Use `FixedClock`, never `DateTime.now()`, in tests. New non-trivial logic needs a test.

## Known debt (do not report unless the PR makes it worse)

`BasahinController`/`SetupController` are oversized; `SettingsController`, `HomeController`, `ShellController` call `notifyListeners()` after awaits; Home/Library controllers don't catch repository errors; ~120 hardcoded paddings remain in views.
