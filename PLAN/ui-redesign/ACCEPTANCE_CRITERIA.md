# UI redesign v2: acceptance criteria

Evidence is from `flutter analyze`, `flutter test` (397 passing, 1 skipped on 2026-11-29), `flutter test test/architecture/` and renders at 390x844 compared with the PNGs. Nothing was run on a phone.

| # | Criterion | Status |
|---|---|---|
| 1 | Poppins is bundled and is the theme font; text tokens match the refs | Met (render check) |
| 2 | Default text scale 1.0; Setup reading offers 1.0 / 1.4 / 2.0 | Met (tests) |
| 3 | Home, Features, Tab bar match their refs | Met (render check) |
| 4 | Lai: chat history, guard note, saved card with Mali, listening screen with Tapos na / Kanselahin | Met (tests, render check). LaiAsk shows Oo / Hindi only (no third option) |
| 5 | Library: search, chips, day sections, flat rows, full-page edit | Met (tests, render check). No quote card on the edit page |
| 6 | Profile list + Settings screen with 3-step pickers | Met (tests). Barangay line and "Itsura ng app" not built |
| 7 | Basahin: Scan, Reading, BasahinRead header, A- / A+, DateFound sheet | Partly met. No reading checklist, progress bar, thumbnail or "Sabihin" mic |
| 8 | Alert screens: numeric time, ringed disc, stacked answers, footnotes | Met (tests) |
| 9 | Setup: "Hakbang n sa 8", question headings, rebuilt bodies, consent last | Mostly met (see handoff for the few open rows) |
| 10 | Sanayin: heading, progress dots, topic list, result discs, thank-you card | Partly met. Free recall, not A/B/C |
| 11 | New screens: Paalala list, Kasaysayan, Settings, Memory edit, Pamilya | Met (tests). Pamilya has no pairing: it says so |
| 12 | Layer rules, no dose fields, captions on every spoken output | Met (architecture test, analyzer) |
| 13 | Phone check (fonts, tab bar, alerts, large text) | **Not done** |
