# Basahin Important Information Recognition & Paalala Integration: architecture

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-10 |

## Component overview
| Layer | Component | Responsibility |
|---|---|---|
| **Model** | `ScannedDocument`, `CandidatePhoneNumber`, `CandidateLocation`, `DocumentType` | Pure-Dart representation of extracted dates, phone numbers, amounts, and locations with context. |
| **Service (NLP)** | `DocumentRules` | Offline extraction of dates, Philippine phone numbers, monetary amounts, and locations/addresses, plus `DocumentType.form` classification. |
| **Controller** | `BasahinController` | Exposes extracted categories, manages item-level save/Paalala selection with `CC-03` confirmation, and persists via `MemoryRepository` (`MemorySource.basahin`) and `ReminderRepository` + `PaalalaController.sync()`. |
| **View** | `BasahinScreen` | Renders organized info cards (Dates, Phone Numbers, Amounts, Locations) reusing `ListCard` and `PinnedConfirm`. |
