# Sanayin (recall practice): PRD

| | |
|---|---|
| **Status** | Approved (2026-11-26, user said "now implement it"; assumptions adopted) |
| **Tier** | L (+ data) |
| **PRD IDs** | SA-01–SA-09; checked every phase: CC-01, CC-02, CC-06, NF-09, NF-10, NF-11, NF-13, NF-14 |
| **Sprint / phase** | 4 (with Paalala) |
| **Code name** | `sanayin` |
| **Last updated** | 2026-11-26 |

## Overview
Once a day, at the practice time chosen in Setup, Alalay asks "Magsanay po tayo sandali?" and then up to three short recall questions built from what the senior saved. Answers are spoken or typed, checked leniently, and answered kindly. Lives at route `/sanayin`, reached from the Mga Gamit tab and from the daily notification.

## Problem
Seniors save items, dates and notes but have no routine for recalling them. Without a gentle daily prompt the study cannot measure recall practice, and without spaced repetition the practice does not follow what was missed.

## Goals
- A daily, offline, template-only practice session (SA-01–SA-03).
- Spaced repetition with the Leitner boxes and category rules (SA-04, SA-05).
- Forgiving, kind, score-free feedback (SA-06, SA-07).
- Every answer logged for evaluation (SA-08, SA-09).

## Users
The senior (primary). The researcher reads the logs later through the CSV export (RE-02, separate feature).

## User stories
- As a senior, I am invited at my practice time and can say "Mamaya na lang", so that practice fits my day. (SA-01)
- As a senior, I am asked only up to three questions, easiest-to-forget first, so that it never feels like a test. (SA-02)
- As a senior, a small mishearing still counts as right, so that I am not marked wrong by the microphone. (SA-06)
- As a senior, a missed question comes back once before I finish, so that I leave having seen the answer twice. (SA-08)

## Functional requirements

| ID | Summary | Priority |
|---|---|---|
| SA-01 | Daily invitation; "Mamaya na lang" postpones | Must |
| SA-02 | At most 3 due items, lowest box first | Must |
| SA-03 | Fixed templates filled from saved memories; no AI; offline | Must |
| SA-04 | Per-category rules for what is practiced and when it retires | Must |
| SA-05 | Leitner boxes 1, 2, 4, 7, 14 days; wrong or "Hindi ko po maalala" goes to Box 1 | Must |
| SA-06 | Normalized, fuzzy answer match against keywords | Must |
| SA-07 | Kind feedback, no scores | Must |
| SA-08 | A missed item is asked once more at the end of the session | Must |
| SA-09 | Every answer logged with date, box and result | Must |
| FR-1 | A daily alarm at the practice time opens `/sanayin` | Must (ASSUMPTION: implied by SA-01) |
| FR-2 | Practice items are created from memories automatically (nothing does this yet) | Must (ASSUMPTION: implied by SA-03/SA-04) |

## Non-functional requirements
- NF-04-style timing for the alarm: ASSUMPTION: same 1-minute target as reminders where exact alarms are allowed.
- NF-06 / NF-07: 64 dp buttons, no overflow at 2.2× text.
- NF-11: log write and Leitner update happen in one transaction.

## Scope
**In:** question builder, schema v4 (`practice_logs.box`), daily alarm, session controller, screen, replies, strings, tests.
**Out:** AI-generated questions (PRD §12), scores or streak displays, practice of medicine logs or home checks, sharing results with family, Researcher CSV export (RE-02), Lai chatbot.

## Dependencies and constraints
- Paalala's `NotificationService` (alarm + tap routing) must be at least phone-verified, or at least stable, before the practice alarm is added to it.
- Lock scope: Sanayin is never locked.
- No dose text anywhere ([CLAUDE.md](../../CLAUDE.md)). No audio stored. No network.
- Do not use `PinnedConfirm` (answer buttons are commented out, a known issue).

## Technical considerations
Reuse, do not rewrite:
- Leitner logic: [practice_item.dart](../../lib/models/practice_item.dart) (`afterCorrect`, `afterWrong`, `postpone`, `retire`).
- Queries: [practice_repository.dart](../../lib/repositories/practice_repository.dart) (`dueItems`, `addLog`, `retireForSource`, `logsSince`).
- Answer check: `TextMatcher.answerMatches` in [text_matcher.dart](../../lib/services/nlp/text_matcher.dart).
- Memory-side retirement already exists in [memory_repository.dart](../../lib/repositories/memory_repository.dart).
- Pattern to copy: Paalala controller, screen and notification wiring ([PLAN/paalala](../paalala/AI_HANDOFF.md)).
- Missing: question builder, session controller, screen, alarm, `practice_logs.box`.

## Assumptions
- ASSUMPTION: Only `PracticeSource.memory` is used for now; `medicine` and `reminder` sources stay unused (SA-04 says medicine logs are never practiced).
- ASSUMPTION: "Mamaya na lang" postpones the item by 2 hours the same day; the PRD gives no length.
- ASSUMPTION: A "Mamaya na lang" given to the daily invitation re-invites 2 hours later, at most once per day.
- ASSUMPTION: The missed item is retested after the last due item in the same session, once only; its second answer is logged but moves no box.
- ASSUMPTION: Typed answers are accepted as well as speech (speech may be unavailable offline without the pack).
- ASSUMPTION: Practice questions are asked in Filipino regardless of the saved text's language.

## Open questions
1. **Little to practice yet.** Only Basahin saves memories today, and Lai (chatbot, the main source of personal info and item locations) is not built. Accept that for now and test with seeded rows, or add a way to seed items? Owner: user. Blocks: nothing in code, but the phone check will show an empty session.
2. Confirm the 2-hour postpone and the retest rule above. Owner: user.
3. Should a session with nothing due say so ("Wala pa po tayong pagsasanayan ngayon") or stay silent when opened from the notification? Owner: user.
4. Was Paalala's phone check completed? Its handoff says Sanayin starts only after the user says "continue". Owner: user. Blocks: all code.
