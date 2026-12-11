# Basahin OCR Enhancement: PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | L + data |
| **PRD IDs** | BA-03, BA-04, BA-05, BA-07, BA-08, BA-09, BA-10, CC-01, CC-02, CC-03, CC-06, CC-07 |
| **Sprint / phase** | Enhancement to Basahin (Phase 2) |
| **Code name** | `basahin-ocr-enhancement` (inside `basahin`) |
| **Last updated** | 2026-12-09 |

## Overview
Enhances **Basahin** (`/basahin`, `OcrService`, `ScannedDocument`, `DocumentRules`, `BasahinController`, `HighlightedText`) to process real-world Philippine documents more reliably across four areas: (1) a normalized OCR document model, (2) pure-Dart line/block sorting and field extraction, (3) word-by-word caption/TTS offset mapping, and (4) future-date Paalala offers and `source: 'basahin'` SQLite saving.

## Problem
Real-world documents (multi-column bills/receipts, wrinkled paper, screenshots) can produce out-of-order lines, ungrouped blocks, or TTS progress offsets that drift from raw OCR text. Furthermore, `ScannedDocument` currently stores only flat `TextLine`s (`text, top, left, height`) without `rawText`, `detectedType`, `extractedDates`, or `candidateAmounts`.

## Goals
- Normalize OCR output into a structured `ScannedDocument` preserving spatial metadata (`width`, block grouping, word spans where available) alongside `rawText`, `detectedType`, `extractedDates`, and `candidateAmounts` (Enhancement 1).
- Provide deterministic, offline, pure-Dart line/block sorting and field extraction without prohibited dose extraction (Enhancement 2; BA-03, BA-09, CC-07).
- Map TTS word progress offsets accurately to OCR caption lines while preserving `Mas mabagal`, `Ulitin`, and graceful line-level fallback (Enhancement 3; BA-04, BA-05).
- Surface future-date Paalala offers only for applicable future dates and persist document summaries with `source: 'basahin'` via existing repositories and confirmation rules (Enhancement 4; BA-07, BA-08, CC-03).

## Users
- **Senior (primary):** Captures or picks documents in Basahin and listens/reads along.
- **Project owner (manual QA):** Tests real-world Philippine documents under varied lighting, paper, and camera conditions.

## User stories
- As a senior, I want Basahin to read multi-column bills and notices in the right order and highlight each spoken word accurately, so that I can follow along easily (BA-03, BA-04, BA-05).
- As a senior, I want Basahin to offer a reminder only for future dates and save a clear summary when I confirm, so that I never miss a deadline or lose important details (BA-07, BA-08, CC-03).

## Functional requirements
| ID | Summary | Priority |
|---|---|---|
| BA-03 | On-device OCR, ordered top to bottom; temporary image deleted after recognition | Must |
| BA-04 | Large captions with word-level highlighting (sentence/line fallback) | Must |
| BA-05 | Read-aloud controls ("Ulitin", "Mas mabagal", "Tigil") | Must |
| BA-07 | Date detection (numeric, English, Filipino) with future-date reminder offer | Must |
| BA-08 | Save short summary as a document memory (`source: 'basahin'`) | Must |
| BA-09 | Medicine labels answered with own words + referral; no dose computed | Must |
| FR-1 | `ScannedDocument` exposes `rawText`, `lines` (with bounding box `width` / block / word spans), `detectedType`, `extractedDates` (with `isFuture`), and `candidateAmounts`. | Must |
| FR-2 | Pure-Dart block/line sorter groups and orders multi-column/noisy OCR lines deterministically offline. | Must |
| FR-3 | Pure-Dart TTS-to-caption mapper aligns `TtsProgress` offsets to OCR line text, handling punctuation/spaces and falling back to line-level highlighting when unavailable. | Must |

## Non-functional requirements
- **NF-03 / NF-07 / NF-14:** Fast offline processing, no overflow at 2.2× text scale, strict MVC with unit tests.
- **CC-05 / CC-06:** Never extract or store medicine doses; no image leaves the phone.

## Scope
**In:**
- Normalized `ScannedDocument` / `TextLine` / `TextWord` models and `OcrService.toDocument()` mapping.
- Pure-Dart block/line sorting, `DocumentType` classification, and `DocumentRules` extraction.
- Pure-Dart TTS-to-caption word offset mapper integrated into `BasahinController`.
- Verifying/hooking `extractedDates` (`isFuture`) to the Paalala offer card and `source: 'basahin'` saving.

**Out:**
- Creating, collecting, or labeling a real-world document dataset (manual QA by project owner).
- Changing SQLite table schemas unless required (existing `memories` and `reminders` tables already support `source: 'basahin'`).
- Extracting or computing medicine doses (PRD §12 non-goal).

## Dependencies and constraints
- Reuses `OcrService` (`google_mlkit_text_recognition`), `DocumentRules`, `DateParser`, `FlutterTtsService`, `HighlightedText`, `MemoryRepository`, `ReminderRepository`, and `BasahinController`.
- Must pass `test/architecture/mvc_imports_test.dart`.

## Assumptions
- `ASSUMPTION:` **No SQLite schema change needed:** Existing `memories` table (`source: 'basahin'`) and `reminders` table already persist everything required by Enhancement 4.
- `ASSUMPTION:` **Supported `DocumentType` values:** `bill`, `medicineLabel`, `notice`, `receipt`, `message`, and `unknown` cover the listed Philippine document types without inventing complex ML classifiers.
- `ASSUMPTION:` **Word spans from ML Kit:** `mlkit.TextLine.elements` provides word-level `text` and `boundingBox`; tests using `TextLine` directly may omit `words` (defaulting to `const []`).

## Open questions
1. **Owner: Project Owner** — Should `ScannedDocument.detectedType` use a specific set of enum values (e.g. `bill`, `receipt`, `medicineLabel`, `notice`, `message`, `unknown`), or a simpler subset?
2. **Owner: Project Owner** — For multi-column documents, should lines within the same ML Kit `TextBlock` stay grouped together before sorting blocks top-to-bottom, left-to-right, or should row tolerance be preserved across blocks?
