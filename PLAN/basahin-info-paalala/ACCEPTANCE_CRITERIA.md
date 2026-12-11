# Basahin Important Information Recognition & Paalala Integration: acceptance criteria

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-10 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| BA-07 | Must | Dates in numeric, English and Filipino formats are found; for a future date the app offers a reminder and "Oo" creates it | | ☐ |
| BA-08 | Must | "I-save ito" stores a short summary as a document memory that the chatbot can recall | | ☐ |
| CC-03 | Must | No row is written to memories or reminders, edited or deleted until the senior answers "Oo" to a repeat-back | | ☐ |
| CC-06 | Must | No audio file is created; no photo leaves the phone; only the transcript or OCR text needed for the answer is sent to the AI | | ☐ |
| CC-07 | Must | With airplane mode on, reading aloud, core saving and recall phrases, reminders and practice all work | | ☐ |

## Feature-specific acceptance criteria
- [ ] **Dates:** Extracts dates with original line context and `isFuture(now)`; past/transaction dates do not auto-create reminders.
- [ ] **Phone Numbers:** Extracts Philippine mobile/landline numbers with nearby labels (`Contact`, `Hotline`, etc.) and ignores unrelated numbers; never auto-dials.
- [ ] **Prices & Amounts:** Extracts monetary amounts (`₱`, `PHP`, `P`) with labels (`Total`, `Subtotal`, `Discount`, `Amount Due`) and ignores receipt/account/phone numbers.
- [ ] **Locations & Addresses:** Extracts addresses/locations (Barangay, City/Municipality, Province, `Address`/`Venue` labels) with original wording; never opens maps.
- [ ] **Organization & Presentation:** `BasahinScreen` displays organized cards for Dates, Phone Numbers, Amounts, and Locations while preserving full OCR text.
- [ ] **Paalala & Memory Save:** Senior can select an extracted item, confirm via `CC-03` repeat-back, and persist to SQLite (`source: 'basahin'` for memories; `Reminder` via `PaalalaController.sync()` for future dates).

## Edge cases
- [ ] Ambiguous/noisy OCR numbers are not misclassified as phone numbers or amounts.
- [ ] Document with zero extracted items shows no empty info cards and keeps full OCR text readable.

## UI / accessibility (every feature)
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget; strings in `StringsFil` / `ReplyTemplates`

## Tests required
- [ ] Unit tests for phone number extraction, location extraction, and `DocumentType.form`.
- [ ] Controller tests for item-level selection, `CC-03` confirmation, `source: 'basahin'` persistence, and Paalala reminder creation.
- [ ] Architecture test (`test/architecture/mvc_imports_test.dart`) passes.

## Definition of Done
- [ ] All applicable rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` · `flutter test` all pass
- [ ] `IMPLEMENTATION_PLAN.md`, `AI_HANDOFF.md`, and `PLAN/README.md` updated
- [ ] `alalay-acceptance-check` skill run; user confirmed real-world phone tests
