# Setup split: AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending |
| **Current phase** | Phase 5 (in-app run + phone check) |
| **Last session** | 2026-12-06 |

## Context
This feature splits the 8-page first-launch Setup into:
- a short 5-page Setup: permissions, text size, voice, downloads, consent;
- a one-at-a-time "Ihanda ang Alalay" card on Home: medicines, family, practice time, phone lock.

See [PRD.md](PRD.md) and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md), [DATA_MODEL.md](DATA_MODEL.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`
- [setup_controller.dart](../../lib/controllers/setup_controller.dart), [setup_steps.dart](../../lib/views/screens/setup/setup_steps.dart), [home_screen.dart](../../lib/views/screens/home/home_screen.dart)

## Progress
- **Done:** Phases 1–4; 5.1 visual render inspected (Setup steps, Home card, 4 task screens, PIN fields). `flutter analyze` clean, `flutter test` 575 passed, `dart format` clean.
- **In progress:** none.
- **Remaining:** 5.2 `verify-alalay` in-app run, 5.3 acceptance check + user phone check.

## Next recommended action
Run `verify-alalay` on a fresh install (flow 1 + 2 in ACCEPTANCE_CRITERIA), then the user's phone check.

## Decisions
- 2026-12-06: Permissions page goes first, right after Magpatuloy on the language page (user).
- 2026-12-06: Consent stays in Setup; PIN / phone sharing becomes a Home card (user).
- 2026-12-06: Home shows one card at a time with Mamaya na (user).
- 2026-12-06: PRD + AC approved by the user ("execute the plan").
- 2026-12-06: "Mamaya na" on every remaining task hides the card for the session instead of cycling (a single last task could never be put off otherwise).
- 2026-12-06: "Ako lang po" now deletes the PIN on Tapos, not on tap, so Back really saves nothing.
- 2026-12-06: The medicines choice now reads "Wala akong gamot" (was "Hindi po"), matching the spoken prompt that names it; `StringsFil.noMeds` removed.
- 2026-12-06: Card buttons are stacked full width; side by side shrank "Mamaya na" to an unreadable size.
- 2026-12-06: Offline model download reuses SettingsController via the new shared `OfflineModelRow` widget (moved out of settings_screen.dart); no new controller dependency.
- 2026-12-06: After a task is saved, Home calls `PaalalaController.sync()` and `SanayinController.sync()` so new medicine alarms and the practice alarm are scheduled at once.

- 2026-12-07 (phone feedback): Text fields put their label **above** the field (`LabeledField`, `lib/views/widgets/labeled_field.dart`) at `titleSmall`, and typed text at `bodyLarge`. The theme no longer hard-codes a 22 px label or 20 px padding (`AlalayTheme.fieldPadding`, `fieldLabelGap`, `fieldGap`). Used in the setup-task forms and Sanayin.
- 2026-12-07: `PillSegments` never cuts a word. Equal segments when every word fits; otherwise segments sized to their words (shrinking to 85% at most); otherwise the choices stack and the track grows. Tested in `test/views/pill_segments_test.dart`; rendered at 1.0× and 2.0× (`SettingsPills_*`, `FamilyFields_*` in render_test).
- 2026-12-07: Hard-coded gaps in `setup_task/task_bodies.dart`, `setup/setup_parts.dart` and `setup/setup_steps.dart` now use `AlalayTheme.space*` tokens.

- 2026-12-07 (phone feedback): Home actions adapt to the text size (`HomeActionCard.fitsHalf`). When "Ano ito?"/"Magsalita" or a hint word ("Kausapin") would not fit a half-width tile, both become full-width rows (disc left, words right, 12 px vertical padding), so no word breaks and both stay above the fold at 2.2× (HO-01). Titles stay one line (`FittedBox` as a last guard). Rendered as `Home_2.0x` in render_test. The tab label "Mga Gamit" is now "Gamit" (`StringsFil.tabFeatures`); the page heading stays "Mga Gamit".

## Blockers and open questions
- An adviser needs to confirm that SU-04/SU-05 can be met through Home cards (PRD open question 1). This does not block the build.

## Known issues
- This work was built on top of uncommitted Setup/theme edits already on `qa/FrontEnd`; both are in the same working tree now.
- `check_replies.py` flags `confirmMedicine` and `nextReminder` (string fragments without "po"); neither line was changed here.
- Profile's "Lock" row opens Settings, which has no lock section. The phone-lock card does not fix this.

## Files touched
- PLAN/setup-split/*, PLAN/README.md, CLAUDE.md
- lib: models/app_settings.dart, services/database/schema.dart, controllers/setup_controller.dart, controllers/setup_task_controller.dart (new), app.dart, routes/app_routes.dart, config/theme.dart (`taskCardEdge`), utils/strings_fil.dart, utils/reply_templates.dart, views/screens/setup/{setup_screen,setup_steps,setup_parts (new)}.dart, views/screens/setup_task/{setup_task_screen,task_bodies}.dart (new), views/screens/home/home_screen.dart, views/screens/settings/settings_screen.dart, views/widgets/{setup_task_card,offline_model_row}.dart (new)
- test: models/app_settings_test, services/database/schema_migration_test, controllers/setup_controller_test, controllers/setup_task_controller_test (new), views/setup_screen_test, views/setup_task_screen_test (new), views/home_screen_test, views/sanayin_screen_test + paalala_screen_test (settings only), visual/render_test

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
