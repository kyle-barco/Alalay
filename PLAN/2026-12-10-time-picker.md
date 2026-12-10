# 2026-12-10 · Senior-friendly wheel time picker (tier S)

PRD IDs: SU-04 (medicine times), SU-05 (practice time), SE-01 (adjust practice time), NF-05 (readability/contrast), NF-06 (64 dp touch targets), NF-07 (large text without overflow), NF-13 (Filipino UI), NF-14 (strict MVC).

## What changed and why (user request)
Replace the stepper + numeric `TextField` time picker dialog in `lib/views/widgets/time_picker_sheet.dart` with a reusable, senior-friendly vertical wheel time picker (`AlalayTimePicker`) matching the visual wheel reference while prioritizing large touch targets, readability, and effortless scrolling:

- **Reusable widget**: `AlalayTimePicker` in `lib/views/widgets/alalay_time_picker.dart`, usable standalone (takes `initialTime`, `onChanged`, optional `title`) and wrapped by `showAlalayTimePicker` in `lib/views/widgets/time_picker_sheet.dart` so all 3 existing call sites (`SettingsScreen`, `MedicinesTaskBody`, `PracticeTaskBody`) use it automatically.
- **No text typing**: Pure wheel selection (no `TextField` or soft keyboard), preventing invalid entries (`< 00`, `> 59`, or non-numeric characters) and keyboard-inset crashes.
- **Three independent columns**:
  - Hours `1–12` (looping).
  - Centered colon `:` between hours and minutes.
  - Minutes `00–59` in 1-minute increments (looping).
  - `AM` / `PM` (bounded 2-item wheel).
- **Visual & senior-friendly ergonomics**:
  - Centered title (`StringsFil.timePickerTitle` = `'Oras'`, overridable).
  - Centered selected row with rounded light-gray highlight band (`context.colors.pickerHighlight` + `context.colors.outlineSoft` edge so selection does not rely on color fill alone).
  - Gradual opacity fade and size/weight hierarchy above and below the selected row.
  - Large 64 dp row height (`AlalayTheme.timePickerItemExtent`) for deliberate, less-sensitive scrolling and comfortable tap-to-step on neighboring items.
  - `Semantics` with `onIncrease` / `onDecrease` for TalkBack accessibility.
  - `FittedBox(fit: BoxFit.scaleDown)` inside columns so 2.2× text scale never overflows on 360×740 screens.
- **Filipino UI**: All labels and semantics live in `StringsFil`.
- **Architecture**: View layer + theme tokens + strings + tests only; no new model, repository, service, controller, route, or DB migration.

## Files
- `lib/config/theme.dart` — `AlalayTheme` time-picker sizing tokens + `AlalayColors.pickerHighlight` (light & dark).
- `lib/utils/strings_fil.dart` — `timePickerTitle`, `timePickerAmShort`, `timePickerPmShort`, `timePickerPeriodLabel`.
- `lib/views/widgets/alalay_time_picker.dart` — reusable `AlalayTimePicker` wheel widget.
- `lib/views/widgets/time_picker_sheet.dart` — `showAlalayTimePicker` dialog wrapping `AlalayTimePicker`.
- `test/views/alalay_time_picker_test.dart` — widget tests (rendering, independent scrolling, looping boundaries, tap-to-select, `onChanged`, 2.2× text scale at 360×740, dark theme, semantics).
- `test/views/setup_task_screen_test.dart` — update custom time picker integration test for the new wheel dialog.

## Verified
- `dart format --set-exit-if-changed` on all modified files: clean (0 changes).
- `flutter analyze`: No issues found.
- `flutter test`: 689 passed, 6 skipped, 0 failed (includes `test/architecture/mvc_imports_test.dart`, 7 new widget tests in `test/views/alalay_time_picker_test.dart`, and updated `test/views/setup_task_screen_test.dart`).

## Open
- [ ] Phone check: confirm wheel scroll feel, text legibility, and tap-to-select comfort on a physical Android phone at 1.0× and 1.4× text sizes in Light and Dark themes.
