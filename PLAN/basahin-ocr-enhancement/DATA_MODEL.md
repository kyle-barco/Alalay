# Basahin OCR Enhancement: data model

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-09 |

## Database impact
- **No SQLite schema changes required.**
- Document summaries continue to be stored in the existing `memories` table with `source = 'basahin'` (`MemorySource.basahin`).
- Future-date reminders continue to be stored in the existing `reminders` table via `ReminderRepository`.

## In-memory model changes (`lib/models/scanned_document.dart` & `lib/models/detected_date.dart`)
- `TextWord`: `{ text, left, top, width, height }`
- `TextLine`: add optional `width` (default `0`), `blockIndex` (default `0`), and `words` (`List<TextWord>`, default `const []`).
- `DocumentType`: `enum DocumentType { bill, receipt, medicineLabel, notice, message, unknown }`
- `ScannedDocument`: add `rawText`, `detectedType`, `extractedDates`, and `candidateAmounts` (all with safe defaults for backward compatibility with existing callers/tests).
- `DetectedDate`: add `bool isFuture(DateTime now)` (or `bool get isFuture` computed against reference time) alongside existing `offersReminder(DateTime now)`.
