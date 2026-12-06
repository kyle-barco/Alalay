# 2026-12-07 · Three text sizes (tier S)

PRD IDs: SU-02 (reading check), SE-01 (Settings), NF-07 (large text).

## What changed and why (user request)
The user asked to cut the text sizes to three, numbered 1 to 3:
- **1**: a new size smaller than the old smallest, **0.85×** ("Maliit").
- **2**: the old smallest, **1.0×** ("Katamtaman"), still the default.
- **3**: the old second largest, **1.4×** ("Malaki").

The old 1.2× step and the 2.0× emergency size are gone. Its Oo/Hindi question went with it (`AppSettings.emergencyTextSize`, `ReplyTemplates.largestTextConfirm`, `StringsFil.textEmergencyHint`, and the pending-confirm state in `SetupController` and `ProfileController`). `ConfirmOverlay` stays as a generic widget, though nothing uses it now.

- `AppSettings.textPresets` = `[0.85, 1.0, 1.4]`. `minTextSize` = 0.85. `maxTextSize` stays 2.2, so a size saved by an older install still loads and shows as the nearest step (2.0 shows as size 3).
- The Settings "A A A" picker letters are drawn at 0.85 / 1.0 / 1.4.
- Layout tests still stress 2.2×, which is larger than any size the senior can now pick.

## Verified
- `flutter analyze`: no issues. `flutter test`: 576 passed (2 skipped).
- Rendered `Setup2_reading` (three lines, the middle one selected) and `route_settings` (three "A").

## Open
- [ ] Phone check: size 1 is still readable for the seniors in the pilot. If it is too small, raise it to 0.9 (one number in `AppSettings.textPresets`).

## Follow-up the same day: header spacing at larger sizes (user's phone screenshots)
- **Reverted edits another agent (Gemini) made to the working tree:**
  - the Settings header: one large "Mga setting" title, a custom back disc and `PageHeader.titleStyle`;
  - `AppRoutes.onGenerateInitialRoutes`, which put Home under deep-linked routes;
  - the Settings list top-gap tweaks;
  - their tests in `lists_and_settings_test.dart`.

  Back to `settingsTitle` "Settings" + `settingsHeading` "Mga setting".
- **`PageHeader` spacing now grows with the text size**, capped at `headerScaleMax`, which is 1.3:
  - The tap slot keeps 8 dp around each disc, so Lai's avatar no longer touches "Lai" and "Mga Gamit" no longer touches the speaker disc.
  - The room above the wave grows. The wave's depth stays `headerCurve`.
  - A new `AlalayTheme.underWave` gap (8 dp, growing with the text) sits between the wave and the page content.
- Tab-root headings (`HeaderIdentity`) stay on one line and shrink at the largest sizes instead of wrapping. Lai's status caption wraps to two lines instead of being cut ("Fili…").
- Tests: `test/views/page_header_test.dart` (1.0× and 1.4×). Renders: `tabs at 1.4x` in render_test (`*_1.4x`), checked in dark.
