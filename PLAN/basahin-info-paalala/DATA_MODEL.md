# Basahin Important Information Recognition & Paalala Integration: data model

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-10 |

## Database impact
- **No SQLite schema changes required.**
- Saved items from Basahin use the existing `memories` table with `source = 'basahin'` (`MemorySource.basahin`).
- Future-date reminders use the existing `reminders` table via `ReminderRepository` with `linkedMemoryId` when a document memory was saved.

## In-memory model changes (`lib/models/scanned_document.dart`)
- Add `DocumentType.form` to `enum DocumentType`.
- `CandidatePhoneNumber`: `{ raw, normalized, label, sourceLine }`
- `CandidateLocation`: `{ text, label, sourceLine }`
- `ScannedDocument`: add `candidatePhoneNumbers` (`List<CandidatePhoneNumber>`) and `candidateLocations` (`List<CandidateLocation>`), defaulting to `const []`.
