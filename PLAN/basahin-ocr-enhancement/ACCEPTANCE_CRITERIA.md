# Basahin OCR Enhancement: acceptance criteria

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-09 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| BA-03 | Must | Text is recognized without internet and ordered top to bottom; the temporary image is deleted after recognition | | ☐ |
| BA-04 | Must | Text shows at the calibrated size; the word being read is highlighted (sentence-level highlighting is an acceptable fallback) | | ☐ |
| BA-05 | Must | "Ulitin", "Mas mabagal" and "Tigil" work while reading | | ☐ |
| BA-07 | Must | Dates in numeric, English and Filipino formats are found; for a future date the app offers a reminder and "Oo" creates it | | ☐ |
| BA-08 | Must | "I-save ito" stores a short summary as a document memory that the chatbot can recall | | ☐ |
| BA-09 | Must | Dose questions are answered only with the label's own words plus a referral; no dose is computed | | ☐ |
| CC-06 | Must | No audio file is created; no photo leaves the phone; only the transcript or OCR text needed for the answer is sent to the AI | | ☐ |
| CC-07 | Must | With airplane mode on, reading aloud, core saving and recall phrases, reminders and practice all work | | ☐ |

## Feature-specific acceptance criteria
- [ ] **Enhancement 1 (Normalized OCR Model):** `ScannedDocument` exposes `rawText`, `lines` (with bounding box and optional word spans), `detectedType`, `extractedDates` (with `isFuture`), and `candidateAmounts`.
- [ ] **Enhancement 2 (Line/Block Sorter & Field Extractor):** Pure-Dart functions group/sort blocks and lines deterministically offline, extract dates and monetary amounts without false-positive numbers, and extract no medicine doses.
- [ ] **Enhancement 3 (Word-by-Word Caption & TTS Mapper):** Spoken `TtsProgress` offsets map accurately to OCR caption lines (handling punctuation/spaces), support `Mas mabagal` and `Ulitin`, and fall back cleanly to line-level highlighting when progress is unavailable.
- [ ] **Enhancement 4 (Future-Date Reminder & "I-save ito" Hook):** Paalala offer card appears only when `extractedDates` contains an applicable future date (`isFuture`), and "I-save ito" saves to SQLite with `source: 'basahin'` after required confirmation.

## Edge cases
- [ ] Incomplete, noisy, or empty OCR output does not crash or fabricate dates/amounts.
- [ ] Multi-column receipts/tables do not interleave unrelated columns on the same line.
- [ ] Past dates do not trigger a Paalala offer card.
- [ ] Unmatched or out-of-range TTS progress offsets fall back to line-level highlighting.

## Tests required
- [ ] Unit tests for `ScannedDocument` normalization, block/line sorting, `DocumentType`, date (`isFuture`) & amount extraction, and TTS-to-caption word mapping.
- [ ] Controller tests for `BasahinController` (word progress mapping, `Mas mabagal`/`Ulitin`, Paalala future-date offer, `source: 'basahin'` persistence).
- [ ] Architecture test (`test/architecture/mvc_imports_test.dart`) passes.

## Definition of Done
- [ ] All applicable rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` · `flutter test` all pass
- [ ] `IMPLEMENTATION_PLAN.md`, `AI_HANDOFF.md`, and `PLAN/README.md` updated
- [ ] `alalay-acceptance-check` skill run; user confirmed real-world phone tests
