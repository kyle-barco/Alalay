# Setup split: implementation plan

| | |
|---|---|
| **Status** | In Progress |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 1 starts |
| **Last updated** | 2026-12-06 |

## Phase overview

| # | Phase | Status | Depends on | PRD IDs |
|---|---|---|---|---|
| 1 | Model + schema v8 | Completed | approval | FR-6, FR-7 |
| 2 | Short Setup (controller + screen) | Completed | 1 | SU-01–03, SU-06–08 |
| 3 | SetupTaskController | Completed | 1 | SU-04, SU-05, FR-3–FR-6 |
| 4 | `/setup-task` screen + Home card + wiring | Completed | 2, 3 | HO-01, HO-02, FR-2 |
| 5 | Visual + in-app check, acceptance | In Progress | 4 | all |

---

## Phase 1: Model + schema v8
**Files:** `lib/models/app_settings.dart`, `lib/services/database/schema.dart`, `test/models/app_settings_test.dart`, schema migration test.
- [x] 1.1 Add `enum SetupTask` and `setupTasksDone`, and update `toMap/fromMap/copyWith`.
- [x] 1.2 Bump `Schema.version` to 8. Update `onCreate` and add the `onUpgrade` step (see DATA_MODEL.md).
- [x] 1.3 Tests: round-trip; v7→v8 migration with `setup_done` = 0 and = 1.

## Phase 2: Short Setup
**Files:** `lib/controllers/setup_controller.dart`, `lib/views/screens/setup/setup_screen.dart`, `setup_steps.dart`, `lib/utils/strings_fil.dart`, `reply_templates.dart`, `app.dart` (inject `LocalLlmService`), tests.
- [x] 2.1 New `SetupStep` order: `language, permissions, reading, listening, downloads, consent, done`. Set `_numbers` and `stepCount = 5`.
- [x] 2.2 Rename `voiceCheck` to `downloads`. Add offline-model download state, reusing ProfileController's logic or a shared helper. Hide it when there is no URL.
- [x] 2.3 `finish()` writes only consent and `setupDone`.
- [x] 2.4 Update `forwardLabelFor` and step titles/prompts. Remove the phone, medicines, practice and family bodies from Setup (they move in Phase 4).
- [x] 2.5 Update `setup_controller_test` and `setup_screen_test`, and the visual render test step list.

## Phase 3: SetupTaskController
**Files:** `lib/controllers/setup_task_controller.dart` (new), `test/controllers/setup_task_controller_test.dart` (new).
- [x] 3.1 Move the medicine (propose/confirm/reject, dose check, schedules), family+names, practice and PIN logic out of SetupController.
- [x] 3.2 Add `nextTask`, `doneCount`, `later()` (session-only queue), `start(task)` and `complete(task)`. Persist through `SettingsController`.
- [x] 3.3 Catch save failures and reply with `ReplyTemplates`. Use `safeNotify` after awaits.
- [x] 3.4 Tests from ACCEPTANCE_CRITERIA "Tests required".

## Phase 4: Task screen, Home card, wiring
**Files:** `lib/views/screens/setup_task/setup_task_screen.dart` + `task_bodies.dart` (new), `lib/views/widgets/setup_task_card.dart` (new), `lib/views/screens/home/home_screen.dart`, `lib/routes/app_routes.dart`, `lib/app.dart`, `lib/config/theme.dart` (only if new tokens are needed), strings, tests.
- [x] 4.1 Move the step bodies into `task_bodies.dart`. The screen has CaptionView, the body and a Tapos button.
- [x] 4.2 `SetupTaskCard` (Simulan / Mamaya na, "n sa 4", Semantics, ≥ 64 dp). Home inserts it after the action row and reloads `home.load()` on return.
- [x] 4.3 Add the `/setup-task` route and the `ChangeNotifierProvider<SetupTaskController>`.
- [x] 4.4 Tests: `setup_task_screen_test`, `home_screen_test` additions; `flutter test test/architecture/`.

## Phase 5: Verification
- [x] 5.1 `flutter test test/visual --dart-define=RENDER_OUT=<dir>`; inspect Setup and Home with the card.
- [ ] 5.2 `verify-alalay` run on a fresh install (flow 1 + 2).
- [ ] 5.3 `graphify update .`, `alalay-acceptance-check`, then stop for the phone check.
