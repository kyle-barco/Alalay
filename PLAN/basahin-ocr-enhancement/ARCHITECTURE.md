# Basahin OCR Enhancement: architecture

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-09 |

## Component overview
| Layer | Component | Responsibility |
|---|---|---|
| **Model** | `ScannedDocument`, `TextLine`, `TextWord`, `DocumentType`, `DetectedDate` | Pure-Dart normalized OCR document representation with spatial metadata, `rawText`, `detectedType`, `extractedDates` (`isFuture`), and `candidateAmounts`. |
| **Service (OCR)** | `OcrService` | Maps `mlkit.RecognizedText` blocks, lines, and word elements into `ScannedDocument` and deletes temporary images. |
| **Service (NLP)** | `DocumentRules`, `TtsCaptionMapper` | Pure-Dart offline block/line sorting, field extraction, and TTS-to-caption word offset mapping. |
| **Controller** | `BasahinController` | Runs normalization/extraction, maps `TtsProgress` via `TtsCaptionMapper`, manages Paalala future-date offers, and saves `Memory` with `MemorySource.basahin`. |
| **View** | `BasahinScreen`, `HighlightedText` | Displays large captions with word/line highlighting, Paalala offer card, and "I-save ito". |

## Dependency rules
- Models import pure Dart only (`test/architecture/mvc_imports_test.dart`).
- Services (`OcrService`, `DocumentRules`, `TtsCaptionMapper`) import models and other services only.
- `BasahinController` coordinates `OcrService`, `DocumentRules`, `TtsCaptionMapper`, `MemoryRepository`, and `ReminderRepository`.
- No new `Provider` or SQLite table is required; `BasahinController` uses pure-Dart `TtsCaptionMapper` with `const` default injection like `TextMatcher`.
