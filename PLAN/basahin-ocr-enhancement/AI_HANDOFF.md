# Basahin OCR Enhancement: AI handoff

| | |
|---|---|
| **Status** | Built, check pending |
| **Current phase** | Phases 1–4 completed; awaiting physical phone QA |
| **Last updated** | 2026-12-09 |

## Progress
- **Phase 1:** Extended `ScannedDocument`, `TextLine`, `TextWord`, `DocumentType`, `CandidateAmount` (`lib/models/scanned_document.dart`) and `DetectedDate.isFuture` (`lib/models/detected_date.dart`); added `test/models/scanned_document_test.dart` (3/3 passed).
- **Phase 2:** Added `DocumentRules.classifyType()` and `DocumentRules.normalize()` (`lib/services/nlp/document_rules.dart`) and updated `OcrService.toDocument()` (`lib/services/ocr_service.dart`) to preserve `rawText`, `width`, `blockIndex`, `TextWord` spans, and normalized metadata; added tests in `test/services/nlp/document_rules_test.dart` (20/20 passed).
- **Phase 3:** Created `TtsCaptionMapper` (`lib/services/nlp/tts_caption_mapper.dart`) and unit tests (`test/services/nlp/tts_caption_mapper_test.dart`, 4/4 passed); integrated into `BasahinController._onProgress` (`lib/controllers/basahin_controller.dart`).
- **Phase 4:** Wired `BasahinController.showDocument` to use normalized `extractedDates` (`offersReminder`) and `detectedType`; ran `dart format lib/ test/`, `flutter analyze --no-pub` (No issues found!), and `flutter test --no-pub` (676 passed, 6 pre-existing skips).

## Next recommended action
- Project owner to conduct manual real-world OCR testing on a physical phone and confirm before running `alalay-acceptance-check` and marking **Done** in `PLAN/README.md`.

## Files touched
- `lib/models/scanned_document.dart`
- `lib/models/detected_date.dart`
- `lib/services/ocr_service.dart`
- `lib/services/nlp/document_rules.dart`
- `lib/services/nlp/tts_caption_mapper.dart`
- `lib/controllers/basahin_controller.dart`
- `test/models/scanned_document_test.dart`
- `test/services/nlp/document_rules_test.dart`
- `test/services/nlp/tts_caption_mapper_test.dart`
- `PLAN/basahin-ocr-enhancement/*`
- `PLAN/README.md`
