# Brand + dark theme: AI handoff

| | |
|---|---|
| **Status** | Built, check pending (fidelity pass 6b open). Nothing committed |
| **Last updated** | 2026-11-30 |
| **Branch** | `feat/brand-dark` (off `feat/ui-redesign-v2`) |

## Done
See IMPLEMENTATION_PLAN.md. `flutter analyze` clean; `flutter test` 414 passing, 2 skipped (opt-in visual and icon tools).

## Decisions
- UI colours follow the screen SVGs (accent `#FFCE3F`). Brand Gold `#F5B300`, Ink `#111111`, Paper are used exactly in the logo, icons and splash.
- Dark colours were taken by pairing each Light SVG fill with the Dark fill drawn at the same glyph position or path (script in the session scratchpad; the results are recorded in `AlalayColors.dark`).
- Type sizes were measured from cairo glyph sets (ascender / 0.74 × 1.331): heading 30 regular, card title 24, list headline 17, body 15, label 13, Lai bubble 19, buttons 17.5.
- Header discs sit 24 dp from the edge inside 64 dp tap slots; headers cap text scale at 1.3 (unchanged).
- The Lai FAB is 72 dp, centred 10 dp below the bar's top edge (inside the bottom bar, not over page content).
- `SettingsController` gained a dispose guard (`_notify`), which clears part of the "notifyListeners after await" debt.

## Not done / differences from the refs
- 6b screens not compared one by one yet (listed in IMPLEMENTATION_PLAN).
- Setup start: the ref centres a larger wordmark with the language pill in the header; ours keeps the "Wika" heading with the wordmark on the left.
- Settings keeps "Tono ng boses" (not in the ref).
- The app label is still `AlalAi`; the brand writes "alalai" (left unchanged).
- Everything listed as out of scope in the PRD (Fam*, Urgent countdown, MedEdit, HomeSpeak, A/B/C practice, role pick).

## Next action
Phone check: launcher and themed icon, splash (Android 12+ and older), notification icon in the status bar, switching Sistema/Maliwanag/Madilim, 2.2× text in dark, TalkBack on Home, Lai and alerts. Then 6b and `alalay-acceptance-check`.

## Validation
`flutter analyze` · `flutter test` · `flutter test test/architecture/` ·
`flutter test test/visual --dart-define=RENDER_OUT=<dir> [--dart-define=THEME=dark]` ·
`flutter test test/tool --dart-define=ICON_OUT=android/app/src/main/res` (regenerates icons).
