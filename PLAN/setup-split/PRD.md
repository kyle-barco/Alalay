# Setup split (short Setup + Home setup cards): PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | M + data |
| **PRD IDs** | SU-01–SU-08, HO-01, HO-02 |
| **Sprint / phase** | 1 (rework of Setup) |
| **Code name** | `setup` (short Setup), `setup_task` (Home cards) |
| **Last updated** | 2026-12-06 |

## Overview
First-launch Setup shrinks from 8 numbered pages to 5. It keeps only the settings the phone needs before Alalay can talk and listen: permissions, text size, voice, downloads and consent. The personal tasks (medicines, family, practice time, phone lock) move to Home. There, one "Ihanda ang Alalay" card shows one task at a time.

## Problem
Seniors meet 8 numbered pages before they reach Home. The pages mix device settings with personal data entry such as medicine names and times, PIN codes and family numbers. Seniors find this overwhelming and may quit before they ever use the app.

## Goals
- Reach Home after at most 5 numbered Setup pages (SU-01, SU-02, SU-03, SU-06, SU-07, SU-08).
- Collect medicines, family number and practice time one task at a time from Home, at the senior's own pace (SU-04, SU-05).
- Keep the two main Home actions one tap away and above the fold (HO-01). Keep "Today at a glance" (HO-02).

## Users
- The senior (primary).
- A helper during Setup or while doing the Home cards (medicines are often entered by a helper).

## User stories
- As a senior, I finish Setup in a few pages and reach Home quickly, so I'm not tired before I start. (SU-01–SU-03, SU-06–SU-08)
- As a senior, I see one small task on Home ("Idagdag ang gamot mo") and can say "Mamaya na", so I'm never forced to do everything at once. (SU-04, SU-05)
- As a helper, I tap Simulan on the medicine card and enter names and times with repeat-back, as Setup did before. (SU-04)

## Functional requirements

| ID | Summary | Priority |
|---|---|---|
| SU-01 | Language choice on the welcome page | Must |
| SU-07 | Permissions page is the **first** numbered page, right after Magpatuloy on the language page | Must |
| SU-02 | Text-size page | Must |
| SU-03 | Voice page (volume, speed, pitch) | Must |
| SU-08 | "Downloads" page: Filipino voice / speech-pack check | Should |
| SU-06 | Consent page, the last numbered page; Setup cannot finish without it | Must |
| SU-04 | Medicine names and times, now collected through the Home "medicines" card | Must |
| SU-05 | Practice time and family number, now collected through the Home "practice" and "family" cards | Must |
| FR-1 | Downloads page also offers the offline Lai model download when `AppConfig.localModelUrl` is set, and hides it otherwise (ASSUMPTION) | Could |
| FR-2 | Home shows a single card "Ihanda ang Alalay · n sa 4" under the two main actions, with **Simulan** and **Mamaya na** | Must |
| FR-3 | Task order: medicines → family (+ your name) → practice time → phone lock (own phone / shared + PIN) | Must |
| FR-4 | Every task has an explicit "none" answer that counts as done: "Wala akong gamot", "Wala po" (family), any picked practice time, "Ako lang po" (phone lock) | Must |
| FR-5 | "Mamaya na" moves to the next unfinished task for this app session only. Nothing is persisted. | Must |
| FR-6 | Finished tasks are saved; the card disappears when all 4 are done | Must |
| FR-7 | Users upgrading from schema v7 with Setup already done see no card | Must |

## Non-functional requirements
- NF-06 (targets ≥ 64 dp) and NF-07 (no overflow at 2.2× text) apply to the new card and the task screen.
- NF-04 (reminder accuracy): a medicine added from the card must schedule reminders exactly as Setup does today.

## Scope
**In:**
- Reorder and trim the Setup steps.
- Add the Downloads step.
- New `setup_tasks_done` settings column (schema v8).
- New `SetupTaskController`, `/setup-task` route and screen, and Home card.
- Move the existing step bodies; no new forms.

**Out:**
- New medicine or reminder editing UI in Paalala.
- Editing tasks again after they're done. Settings already covers practice time and family phone; medicines are edited via Lai.
- Family pairing (PRD §12 non-goal).
- A lock section in Settings (known gap, separate fix).

## Dependencies and constraints
- Lock scope: Home must never be locked. The phone-lock card only sets the Library/Pamilya lock.
- No doses: `dosePattern` stays enforced in the moved medicine form.
- Consent must be accepted before any personal data is saved. This holds because consent is the last Setup page and cards appear only on Home.
- Notification permissions are granted in Setup, before the first medicine is added from a card.

## Technical considerations
Code to reuse:
- [setup_controller.dart](../../lib/controllers/setup_controller.dart) logic: `proposeMedicine`, `confirmMedicine`, `_savePractice`, `savePin`, family save.
- [setup_steps.dart](../../lib/views/screens/setup/setup_steps.dart) bodies.
- `MedicineRepository.replaceSeniorSchedules`, `FamilyRepository.save`, `LockService`.
- `ProfileController`'s offline-model download for FR-1.

## Assumptions
- ASSUMPTION: SU-04 and SU-05 say "Setup". Meeting them through Home cards right after Setup is acceptable to the panel and adviser. **Flag for the adviser.**
- ASSUMPTION: the offline Lai model download belongs on the Downloads page (FR-1). It stays available in Settings too.
- ASSUMPTION: "your name" (senior name) is asked on the family card. Until then the greeting has no name.

## Open questions
1. Adviser: does moving SU-04/SU-05 out of Setup need a PRD wording change? Owner: user. This does not block the build.
