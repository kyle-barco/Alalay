# Basahin Important Information Recognition & Paalala Integration: PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | L + data |
| **PRD IDs** | BA-03, BA-07, BA-08, CC-01, CC-02, CC-03, CC-06, CC-07, PA-07, PA-09 |
| **Sprint / phase** | Enhancement to Basahin (Phase 2) & Paalala (Phase 4) |
| **Code name** | `basahin-info-paalala` |
| **Last updated** | 2026-12-10 |

## Overview
Extends **Basahin** (`ScannedDocument`, `DocumentRules`, `BasahinController`, `BasahinScreen`) so it recognizes and organizes four categories of important information from scanned Philippine documents—**Dates**, **Phone Numbers**, **Prices/Amounts**, and **Locations/Addresses**—and lets seniors review, select, and save them using the existing `CC-03` confirmation flow and **Paalala** / `MemorySource.basahin` persistence.

## Problem
Currently Basahin extracts only dates and amounts internally and surfaces a single date reminder card plus a whole-document `"I-save ito"` summary. Seniors scanning bills, notices, receipts, or appointments cannot easily review phone numbers, amounts, locations, and multiple dates in organized cards or choose specific items to save into Paalala/Mga Alaala.

## Goals
- Extract and organize **Dates**, **Phone Numbers**, **Prices/Amounts**, and **Locations/Addresses** offline with original text and surrounding context preserved.
- Extend `ScannedDocument` with `candidatePhoneNumbers`, `candidateLocations`, and `DocumentType.form`.
- Display extracted items in clear, accessible sections/cards in `BasahinScreen` without replacing the full OCR text.
- Let seniors review and select items to save with `CC-03` repeat-back confirmation, using `MemorySource.basahin` (`source: 'basahin'`) and existing `ReminderRepository` / `PaalalaController` for future dates.

## Users
- **Senior (primary):** Reviews extracted details from scanned documents and saves chosen items or reminders.
- **Project owner (manual QA):** Tests real-world Philippine documents under varied conditions.

## User stories
- As a senior, I want Basahin to group dates, phone numbers, amounts, and locations into clear cards with their labels, so that I can find key details without reading every line (BA-07, BA-08).
- As a senior, I want to pick which extracted date, phone number, amount, or location to save after confirming, so that only the details I want are saved to my memories or Paalala reminders (CC-03, BA-07, BA-08).

## Functional requirements
| ID | Summary | Priority |
|---|---|---|
| BA-07 | Dates in numeric, English and Filipino formats are found; for a future date the app offers a reminder and "Oo" creates it | Must |
| BA-08 | "I-save ito" stores a short summary as a document memory that the chatbot can recall | Must |
| CC-03 | No row is written to memories or reminders, edited or deleted until the senior answers "Oo" to a repeat-back | Must |
| FR-1 | Extract Philippine mobile/landline phone numbers with nearby label/context, avoiding unrelated numbers. | Must |
| FR-2 | Extract Philippine addresses/locations (barangay, city/municipality, province, venue/address labels) with original wording, avoiding false positives. | Must |
| FR-3 | Organize Dates, Phone Numbers, Prices/Amounts, and Locations into reviewable UI cards in `BasahinScreen` with selection/save actions. | Must |
| FR-4 | Save selected items as `Memory` (`source: MemorySource.basahin`) or `Reminder` (for future dates) via existing repositories and `CC-03` confirmation. | Must |

## Non-functional requirements
- **CC-06 / CC-07:** Fully offline extraction; no photo leaves the phone.
- **NF-06 / NF-07 / NF-14:** ≥ 64 dp touch targets, no overflow at 2.2× text scale, strict MVC.
- **PA-09 / CC-05:** Never extract or store medicine doses.

## Scope
**In:**
- `DocumentType.form`, `CandidatePhoneNumber`, `CandidateLocation` in `ScannedDocument`.
- Offline phone number & location extractors in `DocumentRules`.
- Organized info cards & item-level save/Paalala selection in `BasahinController` and `BasahinScreen`.

**Out:**
- Auto-dialing phone numbers or opening external map apps.
- Auto-saving or auto-creating reminders without user action/confirmation.
- Creating a separate database table or duplicate saving system.

## Dependencies and constraints
- Reuses `ScannedDocument`, `DocumentRules`, `BasahinController`, `MemoryRepository`, `ReminderRepository`, `PaalalaController`, `ListCard`, and `PinnedConfirm`.

## Assumptions
- `ASSUMPTION:` **Receipt/past dates:** Non-future dates (such as receipt transaction dates) can be saved as a `Memory` (`source: 'basahin'`) for recall, but are never offered as `Paalala` reminders (`offersReminder(now)` remains false).
- `ASSUMPTION:` **Item-level save target:** Saving a selected phone number, amount, or location stores a `Memory` (`MemoryCategory.document`, `source: MemorySource.basahin`) so the chatbot and Mga Alaala can recall it; saving a selected future date offers `Paalala` reminder creation via `ReminderRepository` + `PaalalaController.sync()`.
- `ASSUMPTION:` **Confirm before saving:** Item-level saves from the new cards follow `CC-03` repeat-back confirmation (`PinnedConfirm` / `ConfirmCard`).

## Open questions
1. **Owner: Project Owner** — When saving a selected phone number, amount, or location, should it always save as `MemoryCategory.document` (`source: 'basahin'`) so it appears under documents in Mga Alaala, or use another category?
2. **Owner: Project Owner** — For `Expiration date` (`DateLabel.expiry`), `DetectedDate.offersReminder(now)` currently returns `false` (per existing `document_rules_test.dart`). Should expiry dates remain excluded from Paalala reminders, or be offered as reminders?
