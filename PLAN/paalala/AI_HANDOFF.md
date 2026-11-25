# Paalala: AI handoff

| | |
|---|---|
| **Feature status** | Draft (plan written, not approved) |
| **Current phase** | — (no code started) |
| **Last session** | 2026-11-25 |

## Context
Exact-time, confirm-only reminders (PRD PA-01–PA-09, phase 4). The reminder rows and state machine exist, but nothing schedules system alarms yet. Plan: [PRD.md](PRD.md) · [ACCEPTANCE_CRITERIA.md](ACCEPTANCE_CRITERIA.md) · [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md) · [ARCHITECTURE.md](ARCHITECTURE.md) · [DATA_MODEL.md](DATA_MODEL.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`, `flutter-android-reminders` (+ its `references/setup-snippets.md`, `references/device-testing.md`)
- [reminder.dart](../../lib/models/reminder.dart), [reminder_repository.dart](../../lib/repositories/reminder_repository.dart), [app.dart](../../lib/app.dart), [main.dart](../../lib/main.dart)

## Progress
- **Done:** planning docs only.
- **In progress:** none.
- **Remaining:** Phases 1–7.

## Next recommended action
Ask the user to review PRD.md + ACCEPTANCE_CRITERIA.md and answer PRD open questions 1–3. After approval, start Phase 1 task 1.1.

## Decisions
- 2026-11-25: Sample plan uses tier L + data. DATA_MODEL exists only for the two PA-07 settings columns; reminders tables are unchanged.

## Blockers and open questions
- Waiting on user approval of PRD and acceptance criteria.
- PRD open questions 1 (PA-07 settings UI), 2 (7-day medicine window), 3 (change Basahin date offer to a pair).

## Known issues
- Today no reminder fires at all: rows are written by Setup and Basahin, but no alarm is scheduled.
- `Medicine.firstReminders` writes only the next occurrence per time (see PRD open question 2).
- Time-zone change while the app stays closed isn't handled without native code (out of scope unless the user asks).

## Files touched
- `PLAN/paalala/*` (docs only)

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
