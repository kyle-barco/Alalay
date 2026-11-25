# Paalala (confirm-only reminders): PRD

| | |
|---|---|
| **Status** | Approved (2026-11-25) |
| **Tier** | L + data |
| **PRD IDs** | PA-01–PA-09 · also touches CC-01, CC-02, CC-07, NF-04, HO-02 |
| **Sprint / phase** | 4 (with Sanayin) |
| **Code name** | `paalala` (route `/paalala`, currently `ComingSoonScreen`) |
| **Last updated** | 2026-11-25 |

## Overview
Paalala alerts the senior at the exact time of a medicine dose, appointment or bill, even with the app closed and the phone locked. The alert asks one yes/no question ("Nakainom na po ba kayo ng …?"), and every answer is logged. The rows already exist (Setup writes medicine reminders, Basahin writes date reminders), but **nothing schedules a system alarm yet**, so today no reminder ever fires.

## Problem
A senior with memory difficulty forgets doses and dates. The PRD names a reminder that doesn't fire as the project's largest risk: on Android 12–14 exact alarms, full-screen alerts and OEM battery savers all stop reminders by default.

## Goals
- Reminders fire within 1 minute with the app closed (PA-01, NF-04).
- The alert can't be missed: full-screen, spoken, captioned, flashing, vibrating by type (PA-02, CC-01), with a heads-up fallback (PA-03).
- Every answer becomes data the rest of the app uses: response log (PA-04), medicine log for "Nakainom na ba ako?" (PA-06), missed status (PA-05).
- Reminders survive reboot and time-zone change (PA-08).

## Users
- **Senior:** receives and answers alerts.
- **Researcher:** later exports `reminder_responses` (RE-02, not in this feature).

## User stories
- As a senior, my phone wakes me with a full-screen alert at medicine time even when the app is closed, so I don't miss a dose. (PA-01, PA-02)
- As a senior, I answer "Oo", "Hindi pa" or "Mamaya na" by tapping or speaking. (PA-04)
- As a senior, if I say "Mamaya na" or don't answer, I'm asked again 10 minutes later, up to three times. (PA-05)
- As a senior, after I answer "Oo" to a medicine reminder, asking "Nakainom na ba ako?" gives the right answer. (PA-06)
- As a senior, I'm reminded of a bill the evening before and the morning of, and I can change those times. (PA-07)
- As a senior, my reminders still come after my phone restarts. (PA-08)

## Functional requirements

| ID | Summary | Pri |
|---|---|---|
| PA-01 | Exact-time alert with app closed | Must |
| PA-02 | Full-screen alert: spoken question, caption, flash, per-type vibration | Must |
| PA-03 | High-priority notification fallback that opens Paalala | Must |
| PA-04 | Oo / Hindi pa / Mamaya na by tap or voice; each answer logged with time | Must |
| PA-05 | Repeat every 10 min, max 3, then missed | Must |
| PA-06 | "Oo" to medicine writes a medicine log | Must |
| PA-07 | Date reminders: evening before + morning of; changeable | Should |
| PA-08 | Rescheduled after reboot / clock / time-zone change | Must |
| PA-09 | No dose in reminder text | Must |
| FR-1 | When the app opens, a pending reminder whose last repeat is past is marked missed with a `none` response | ASSUMPTION (from `flutter-android-reminders` skill rule 8) |
| FR-2 | Medicine occurrences are scheduled as a rolling 7-day window of concrete dated rows | ASSUMPTION (skill rule 9; see Open question 2) |
| FR-3 | If exact alarms are denied, schedule inexact and tell the senior how to fix it; never fail silently | ASSUMPTION (skill rule 4) |

## Non-functional requirements
- **NF-04:** delay ≤ 1 min where exact alarms are allowed. Device-only proof.
- **NF-11:** answer + status change + medicine log written in one transaction.
- **NF-06 / NF-07:** answer buttons ≥ 64 dp, no overflow at 2.2× text.

## Scope
**In:** `NotificationService`, alarm scheduling and repeats, Paalala alert screen, answer handling, reconcile and reschedule on start/resume, PA-07 evening/morning date reminders and their settings, manifest receivers, notification-tap routing (warm and cold start).
**Out:**
- "Nakainom na ako" from chat (CH-09) belongs to the Chatbot feature, though this feature exposes the controller method it will call.
- Voice-created reminders (CH-07): Chatbot.
- Sanayin's daily practice alarm (SA-01): Sanayin will reuse `NotificationService`.
- Any dose logic, interaction checks, caregiver notifications (PRD §12).
- A native `BroadcastReceiver` for time-zone change while the app stays closed (ask first; skill rule 10).

## Dependencies and constraints
- Packages already in `pubspec.yaml`: `flutter_local_notifications 23.0.3`, `timezone 0.11.2`, `flutter_timezone 5.1.1`, `speech_to_text`, `vibration`. **No new dependency.**
- Manifest already declares `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. It lacks `RECEIVE_BOOT_COMPLETED` and the plugin receivers.
- `compileSdk = 37` and core library desugaring are already set in `android/app/build.gradle.kts`.
- CLAUDE.md: reminders and the Paalala screen are **never** behind the PIN/biometric lock. No dose text (`dosePattern`).

## Technical considerations
Reuse, don't rebuild:
- [reminder.dart](../../lib/models/reminder.dart): state machine `confirm` / `snooze` / `markMissed` / `expire` / `nextOccurrence`, `repeatInterval = 10 min`, `maxRepeats = 3`, dose validation.
- [reminder_response.dart](../../lib/models/reminder_response.dart): `oo / hindi_pa / mamaya_na / none`.
- [reminder_repository.dart](../../lib/repositories/reminder_repository.dart): `insert` (sets `notification_id = id`), `listPending`, `pendingDueBy`, `addResponse`, `nextPending` (Home, HO-02).
- [feedback_service.dart](../../lib/services/feedback_service.dart): `FeedbackPattern.medicine` / `.appointment` already differ (PA-02).
- [MainActivity.kt](../../android/app/src/main/kotlin/com/alalayai/alalay/MainActivity.kt): `canUseFullScreenIntent` / `openFullScreenIntentSettings` channel already exists (PA-03).
- `flutter-android-reminders` skill: manifest snippets, channel rules, ID math, device tests.

## Assumptions
- ASSUMPTION: default date-reminder times are 19:00 (evening before) and 08:00 (morning of), stored in `settings` (skill rule 12).
- ASSUMPTION: the Paalala screen is one screen used both for the live alert and for the fallback tap.
- ASSUMPTION: notification ID = `notification_id * 10 + attempt` (attempt 0–3), with no schema change (skill rule 7).

## Open questions
1. **PA-07 settings UI:** add the two times to the Profile tab now, or only store defaults in this phase? (Blocks Phase 6 scope.) Owner: user.
   **Answered 2026-11-25: no Profile UI; store defaults only.**
2. **Medicine window:** today `Medicine.firstReminders` writes one pending occurrence per time, and the next is only made on answer. If the app isn't opened for a day, later doses never get alarms. Adopt the 7-day rolling window (FR-2)? Owner: user. Recommendation: yes, it reuses `nextOccurrence`.
3. Basahin's existing `acceptDateOffer` creates one reminder at `defaultReminderHour`. OK to change it to the evening-before + morning-of pair? Owner: user.
