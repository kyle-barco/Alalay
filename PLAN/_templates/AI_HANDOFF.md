# <Feature name>: AI handoff

<!-- The living document. Read it FIRST when resuming this feature; update it
     LAST before ending a session. Point to plan phases and task numbers; don't
     copy plan content here. Keep it under one screen where possible. -->

| | |
|---|---|
| **Feature status** | Draft <!-- matches PLAN/README.md index --> |
| **Current phase** | — <!-- e.g. Phase 2, task 2.3 --> |
| **Last session** | YYYY-MM-DD |

## Context
<!-- 2–3 sentences: what this feature is and links to PRD.md / IMPLEMENTATION_PLAN.md. -->

## Read before coding
<!-- The files and skills the next agent must load, in order. -->
- [CLAUDE.md](../../CLAUDE.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`

## Progress
- **Done:** <!-- phases/tasks completed and verified (tests named) -->
- **In progress:** <!-- task + what is half-done, uncommitted, or failing -->
- **Remaining:** <!-- phase numbers -->

## Next recommended action
<!-- One concrete step, e.g. "Start Phase 2 task 2.1: write NotificationService abstract class + FakeNotifications". -->

## Decisions
<!-- Dated, one line each, with the reason. Confirmed assumptions move here from PRD.md. -->

## Blockers and open questions
<!-- What is blocked, on whom, since when. -->

## Known issues
<!-- Bugs or gaps found but not fixed in this feature. -->

## Files touched
<!-- Running list of files changed by this feature (helps catch unrelated edits). -->

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
