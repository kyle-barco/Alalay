# Fix custom medicine/practice time picker crash (2026-12-10)

| | |
|---|---|
| **Tier** | S (bug fix) |
| **PRD IDs** | SU-04, SU-05, SE-01, NF-06, NF-07 |
| **Status** | Built, check pending |

## Root cause
`MedicinesTaskBody._pickTime`, `PracticeTaskBody.pick`, and `SettingsScreen._pickPracticeTime` called Flutter's Material `showTimePicker(..., initialEntryMode: TimePickerEntryMode.input)`. In Flutter's `time_picker.dart`, `_kTimePickerMinInputSize` has height `196.0` while `_kTimePickerInputMinimumHeight` is `216.0`; when the soft keyboard opens and shrinks `allowedSize.height` to `< 216.0` (e.g. `214.2`), Flutter's `AnimatedContainer` constructs `BoxConstraints(minHeight: 216.0, maxHeight: 214.2; NOT NORMALIZED)` and crashes.

## Fix
- Add `showAlalayTimePicker` (`lib/views/widgets/time_picker_sheet.dart`), a scrollable, keyboard-safe, `2.2×` text-scale-safe modal bottom sheet with `≥ 64 dp` `−`/`+` steppers, direct numeric `Oras`/`Minuto` inputs, and `PillSegments` for `AM`/`PM`.
- Replace all three `showTimePicker` calls (`task_bodies.dart` and `settings_screen.dart`) with `showAlalayTimePicker`.
- Add a regression widget test in `test/views/setup_task_screen_test.dart` covering custom medicine time selection at `maxTextSize` with keyboard `viewInsets` active.
