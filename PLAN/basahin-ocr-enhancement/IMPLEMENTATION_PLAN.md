# Basahin OCR Enhancement: implementation plan

| | |
|---|---|
| **Status** | Completed |
| **Last updated** | 2026-12-09 |

Phases follow strict MVC layer order: **Model → Service → Controller → View**.

---

## Phase 1 — Normalized OCR Document Model (`lib/models/`)
**Status:** Completed  
**Objective:** Extend `TextLine`, `ScannedDocument`, and `DetectedDate` with `rawText`, `width`, `blockIndex`, `TextWord` spans, `DocumentType`, `extractedDates` (`isFuture`), and `candidateAmounts`.  
**Files:**
- Modify `lib/models/scanned_document.dart`
- Modify `lib/models/detected_date.dart`
- Create/Modify `test/models/scanned_document_test.dart`
**Tasks:**
- [x] 1.1 Add `TextWord`, `DocumentType`, and optional spatial/extracted fields to `TextLine` and `ScannedDocument`.
- [x] 1.2 Add `isFuture(DateTime now)` helper to `DetectedDate`.
- [x] 1.3 Add unit tests for `ScannedDocument` normalization and `DetectedDate.isFuture`.
**Validation:** `flutter test --no-pub test/models/scanned_document_test.dart`

## Phase 2 — Line/Block Sorter, Field Extractor & OCR Mapping (`lib/services/`)
**Status:** Completed  
**Objective:** Implement block-aware sorting, `DocumentType` classification, and normalized `ScannedDocument` assembly in `OcrService` and `DocumentRules`.  
**Files:**
- Modify `lib/services/ocr_service.dart`
- Modify `lib/services/nlp/document_rules.dart`
- Modify `test/services/nlp/document_rules_test.dart`
**Tasks:**
- [x] 2.1 Update `OcrService.toDocument()` to preserve `rawText`, `width`, `blockIndex`, and `TextWord` spans, and populate normalized fields via `DocumentRules`.
- [x] 2.2 Add block/column-aware sorting and `classifyType()` in `DocumentRules` without dose extraction.
- [x] 2.3 Add unit tests for multi-column sorting, incomplete OCR handling, and field extraction.
**Validation:** `flutter test --no-pub test/services/nlp/document_rules_test.dart`

## Phase 3 — Word-by-Word Caption & TTS Mapper (`lib/services/nlp/` & `BasahinController`)
**Status:** Completed  
**Objective:** Map `TtsProgress` offsets to OCR caption lines accurately, handling punctuation/spaces and falling back cleanly.  
**Files:**
- Create `lib/services/nlp/tts_caption_mapper.dart`
- Create `test/services/nlp/tts_caption_mapper_test.dart`
- Modify `lib/controllers/basahin_controller.dart`
- Modify `test/controllers/basahin_controller_test.dart`
**Tasks:**
- [x] 3.1 Implement pure-Dart `TtsCaptionMapper` to map spoken `TtsProgress` to OCR line `(start, end)` spans.
- [x] 3.2 Integrate `TtsCaptionMapper` into `BasahinController._onProgress` and verify `Mas mabagal` / `Ulitin` and fallback.
- [x] 3.3 Add unit and controller tests for word mapping, punctuation handling, and fallback.
**Validation:** `flutter test --no-pub test/services/nlp/tts_caption_mapper_test.dart test/controllers/basahin_controller_test.dart`

## Phase 4 — Future-Date Reminder & "I-save ito" Hook Verification
**Status:** Completed  
**Objective:** Ensure `BasahinController` uses `ScannedDocument.extractedDates` (`isFuture`) for Paalala offers and `source: 'basahin'` for saving, and verify UI integration.  
**Files:**
- Modify `lib/controllers/basahin_controller.dart`
- Modify `test/controllers/basahin_controller_test.dart`
- Modify `test/views/basahin_screen_test.dart` (if present, or verify existing view tests)
**Tasks:**
- [x] 4.1 Wire `BasahinController.showDocument` to use normalized `extractedDates` (`isFuture`) for `_dateOffers`.
- [x] 4.2 Verify `source: 'basahin'` persistence and Paalala offer visibility in controller/widget tests.
- [x] 4.3 Run full `dart format lib/ test/`, `flutter analyze --no-pub`, and `flutter test --no-pub`.
**Validation:** `dart format lib/ test/`, `flutter analyze --no-pub`, `flutter test --no-pub`
