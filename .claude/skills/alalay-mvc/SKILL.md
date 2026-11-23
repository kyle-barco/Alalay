---
name: alalay-mvc
description: How to add or change code in the Alalay Flutter app without breaking its strict MVC architecture — where each file goes, what it may import, how controllers, repositories, services and views talk, how to wire providers in app.dart, how to write schema migrations, and how to test with the project's fakes. Use this whenever you write or edit Dart in the Alalay repo (lib/ or test/) — a new screen, controller, repository, service, model, table, route or test — even when the request only says "build Basahin", "start phase 3", "add the Sanayin screen" or "fix this controller" and never mentions MVC.
---

# Alalay MVC

Alalay is a capstone project. The panel grades it partly on following **strict MVC**
(NF-14: "Strict MVC; zero `flutter analyze` issues; unit tests for all parsing and
scheduling rules"). The layer rules are not stylistic preference: they are enforced by
`test/architecture/mvc_imports_test.dart`, so a violation fails `flutter test`.
Read the existing code before adding to it. `lib/controllers/setup_controller.dart` is the
reference controller, and `lib/repositories/reminder_repository.dart` is the reference
repository.

## The three layers

| Layer | Folders | May import | Must never |
|---|---|---|---|
| **Model** | `lib/models/` entities, `lib/repositories/` (the only SQL), `lib/services/` (plugin wrappers, Gemini, NLP rules, database) | Models: pure Dart only. Repositories and services: plugins, `foundation.dart`, other models | Import `material`/`widgets`/`cupertino`; know which screen is open |
| **Controller** | `lib/controllers/` — one `ChangeNotifier` per screen or flow | `package:flutter/foundation.dart`, models, repositories, services, `utils/`, `config/` | Import widgets or any `sqflite*` package; hold a `BuildContext`; navigate |
| **View** | `lib/views/screens/<module>/`, `lib/views/widgets/` | Flutter widgets, `provider`, controllers, models (read-only display), `config/theme.dart`, `routes/`, `utils/strings_fil.dart` | Import `repositories/` or `services/`; run SQL; call the AI; parse dates; contain business logic |

The flow goes in one direction: **View → Controller → Model → Controller state → View redraw.**
Views read state with `context.watch<T>()` (or `context.select`) and call actions with
`context.read<T>()`.

Navigation belongs to views. A controller returns an outcome (for example
`Future<bool> finish()`) or exposes a state flag. The view then pushes the route. The only
exception is notification taps, which use `AppRoutes.navigatorKey` from `main.dart` or the
notification service callback (see the `flutter-android-reminders` skill).

## Adding a feature: work in this order

Building inside-out keeps each layer testable before the next one depends on it.

1. **Entity** in `lib/models/`. It is pure Dart and holds the business rules (for example
   `Reminder.confirm()/snooze()/markMissed()` and the Leitner box moves in `PracticeItem`).
   Throw `ValidationException(field, message)` for bad input. Enums carry a `dbValue` and a
   `fromDb` that throws on unknown values. Give it `toMap()`, `factory fromMap()` and
   `copyWith()` like `lib/models/memory.dart`.
2. **Schema** in `lib/services/database/schema.dart` (only if the tables change). Follow the
   three steps in its doc comment: bump `version`, add an `if (oldVersion < N)` step to
   `onUpgrade`, and update `onCreate` so fresh installs match. Never edit a shipped migration,
   because pilot phones already ran it.
3. **Repository** in `lib/repositories/`. This is the only code that runs SQL. Use
   parameterized queries only (`where: 'id = ?', whereArgs: [id]`) and never interpolate
   values into SQL. Return model objects, never raw maps. Wrap multi-row writes in
   `_db.transaction` (NF-11: no saved memory or log is lost). Store `item_normalized` through
   `Synonyms` when saving a memory.
4. **Service** in `lib/services/`, if a plugin or rule engine is needed. Make it abstract
   **only** if tests need a fake. The brief allows exactly five abstract services:
   `AiService`, `SpeechService`, `TtsService`, `NotificationService`, `Clock`. Everything else
   stays concrete. If a test needs to stub a concrete service, subclass it as
   `FakeFeedback extends FeedbackService` does.
5. **Controller** in `lib/controllers/` (see the pattern below).
6. **View** in `lib/views/screens/<module>/` and reusable pieces in `lib/views/widgets/`.
   UI text comes from `lib/utils/strings_fil.dart`. Spoken text comes from
   `lib/utils/reply_templates.dart`. Never write a string literal in a view.
7. **Wire it once** in `lib/app.dart`'s `MultiProvider`, in the existing order
   **services → repositories → controllers**. Use constructor injection with
   `c.read<Dep>()`. Add an optional constructor parameter to `AlalayApp` for any new device
   service, so `pumpAlalay` can pass a fake. `SettingsController` stays at the root, because
   text size and voice affect every screen.
8. **Route** in `lib/routes/app_routes.dart`. Replace `ComingSoonScreen` for the module.
9. **Tests** under `test/` mirroring `lib/` (see below). Then run
   `flutter analyze && flutter test`. Both must be clean.

## Controller pattern

```dart
import 'package:flutter/foundation.dart';            // the only Flutter import allowed

import '../repositories/memory_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import 'spoken_reply_mixin.dart';

class MemoriesController extends ChangeNotifier with SpokenReplyMixin {
  MemoriesController({
    required this._memories,
    required this.tts,
    required this.feedback,
    required this._clock,
  });

  @override
  final TtsService tts;          // SpokenReplyMixin needs these two
  @override
  final FeedbackService feedback;
  final MemoryRepository _memories;
  final Clock _clock;            // never DateTime.now(): tests use FixedClock

  // Private mutable state, public read-only getters.
  List<Memory> _items = const [];
  List<Memory> get items => List.unmodifiable(_items);

  Future<void> load() async {
    _items = await _memories.all();
    safeNotify();                // not notifyListeners(): safe after async gaps
  }
}
```

Key points:
- Mix in `SpokenReplyMixin` for every controller that speaks. `say()` sets the caption,
  vibrates and speaks together, which satisfies CC-01 ("nothing is sound-only"). It also
  gives the view `repeatCaption()` (Ulitin) and `repeatSlower()` (Mas mabagal) for free.
- Call `safeNotify()` after every `await`, because the screen may have been disposed.
- Writes go through a **pending → confirm** step: hold a `_pending...` value, ask the
  repeat-back question with `FeedbackPattern.confirm`, and write only in the "Oo" handler
  (CC-03). The `alalay-safety-and-voice` skill covers the wording and the safety pipeline.
- Tag code with the PRD requirement ID it implements (`// SU-04`, `// CH-09`). The
  acceptance check traces these.

## Tests

- `test/helpers/fakes.dart` provides `FakeTts` (records `spoken`), `FakeSpeech` (queue results),
  `FakeFeedback` (records `played`) and `FakePermissions`. Add new fakes there: `FakeAi`,
  `FakeNotifications`.
- `test/helpers/test_database.dart` provides `openTestDatabase()`, which runs the real schema
  on in-memory SQLite through `sqflite_common_ffi`. Use it for repository and controller
  tests instead of mocking SQL.
- `test/helpers/pump_app.dart` provides `pumpAlalay()`, which pumps the whole app at 360×740
  (budget phone) with fakes. Use it for widget tests, and test at the largest text size too
  (NF-07: no clipped text).
- Use `FixedClock(DateTime(2026, 11, 23, 10))` for anything time-dependent.
- A controller test should assert on what was **spoken** (`tts.spoken`), what was
  **vibrated** (`feedback.played`), and what was **written** (query the repository), not on
  private state.

## Things that are banned, and why

- **Packages:** Firebase Auth, Firestore, Storage, FCM, GetX, Riverpod, BLoC, drift, Hive, any
  backend server, any login. The study promises no accounts and no cloud copy of personal
  data. Add allowed packages with `flutter pub add <name>`, then pin the exact resolved
  version (no `^`) in `pubspec.yaml`, as the existing entries are.
- **Layers:** no `domain/`, `usecases/`, `data/`, view-models or Clean Architecture folders.
  The panel expects plain MVC, and extra layers read as not following the brief.
- **Shortcuts:** no SQL outside repositories and `services/database`; no `DateTime.now()` in
  controllers or repositories (inject `Clock`); no hard-coded DB key; no `print` (use
  `AppLogger`).

## When a phase is finished

Run the `alalay-acceptance-check` skill. Then stop and wait for the user to say "continue"
before starting the next phase.
