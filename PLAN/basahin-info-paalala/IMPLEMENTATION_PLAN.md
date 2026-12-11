# Basahin Important Information Recognition & Paalala Integration: implementation plan

| | |
|---|---|
| **Status** | Completed |
| **Last updated** | 2026-12-10 |

Phases follow strict MVC layer order: **Model → Service → Controller → View**.

---

## Phase 1 — Model Extensions (`lib/models/scanned_document.dart`)
**Status:** Completed  
**Objective:** Add `DocumentType.form`, `CandidatePhoneNumber`, and `CandidateLocation` to `ScannedDocument`.  
**Files:**
- Modify `lib/models/scanned_document.dart`
- Modify `test/models/scanned_document_test.dart`
**Tasks:**
- [x] 1.1 Add `DocumentType.form`, `CandidatePhoneNumber`, and `CandidateLocation`.
- [x] 1.2 Add `candidatePhoneNumbers` and `candidateLocations` to `ScannedDocument` and `copyWith`.
- [x] 1.3 Add unit tests in `test/models/scanned_document_test.dart`.
**Validation:** `flutter test --no-pub test/models/scanned_document_test.dart`

## Phase 2 — Phone & Location Extractors (`lib/services/nlp/document_rules.dart`)
**Status:** Completed  
**Objective:** Implement offline Philippine phone number and location/address extraction and `DocumentType.form` classification.  
**Files:**
- Modify `lib/services/nlp/document_rules.dart`
- Modify `test/services/nlp/document_rules_test.dart`
**Tasks:**
- [x] 2.1 Implement `phoneNumbers(ScannedDocument)` with label/context preservation and false-positive guards.
- [x] 2.2 Implement `locations(ScannedDocument)` for Philippine addresses/barangays/cities/venues.
- [x] 2.3 Update `classifyType()` (for `DocumentType.form`) and `normalize()` to populate phone numbers and locations.
- [x] 2.4 Add unit tests for phone numbers, locations, and `DocumentType.form`.
**Validation:** `flutter test --no-pub test/services/nlp/document_rules_test.dart`

## Phase 3 — Controller Selection & Paalala/Memory Save (`BasahinController`)
**Status:** Completed  
**Objective:** Expose extracted info lists and item-level save/Paalala actions with `CC-03` confirmation.  
**Files:**
- Modify `lib/controllers/basahin_controller.dart`
- Modify `test/controllers/basahin_controller_test.dart`
**Tasks:**
- [x] 3.1 Expose `extractedDates`, `candidatePhoneNumbers`, `candidateAmounts`, `candidateLocations` on `BasahinController`.
- [x] 3.2 Add `saveExtractedItem({required String item, required String content, DateTime? eventDate})` using `MemorySource.basahin` and `CC-03` confirmation (`_pendingSave`).
- [x] 3.3 Add `offerDateReminder(DetectedDate)` so any future date can trigger the Paalala offer flow.
- [x] 3.4 Add controller tests for item-level saving and Paalala integration.
**Validation:** `flutter test --no-pub test/controllers/basahin_controller_test.dart`

## Phase 4 — Organized Info Cards UI (`BasahinScreen`)
**Status:** Completed  
**Objective:** Display organized Dates, Phone Numbers, Amounts, and Locations cards in `BasahinScreen` with save/Paalala actions.  
**Files:**
- Modify `lib/utils/strings_fil.dart`
- Modify `lib/views/screens/basahin/basahin_screen.dart`
- Run full validation (`dart format`, `flutter analyze`, `flutter test`)
**Tasks:**
- [x] 4.1 Add Filipino section/action strings to `StringsFil`.
- [x] 4.2 Render organized info cards in `BasahinScreen._Showing` reusing `ListCard` and `PinnedConfirm`.
- [x] 4.3 Run `dart format lib/ test/`, `flutter analyze --no-pub`, and `flutter test --no-pub`.
**Validation:** `dart format lib/ test/`, `flutter analyze --no-pub`, `flutter test --no-pub`
