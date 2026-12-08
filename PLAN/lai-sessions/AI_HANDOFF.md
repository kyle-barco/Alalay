# Lai session history: AI handoff

| | |
|---|---|
| **Feature status** | In Progress |
| **Current phase** | Phase 5 (acceptance check, phone check) |
| **Last session** | 2026-12-09 |

## Context
Lai's chat is split into sessions, with a history screen behind a ☰ icon on the Lai page. Since 2026-12-09 there is one history: app messages join the current chat as "Abiso" notices (schema v10), and the history is a Claude-style side panel that opens from the ☰ with a circle reveal. See [PRD.md](PRD.md), [DATA_MODEL.md](DATA_MODEL.md) and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md), [lai-bubble/AI_HANDOFF.md](../lai-bubble/AI_HANDOFF.md)
- Skills: `alalay-mvc` (migrations), `alalay-safety-and-voice` (confirm-first delete, strings)

## Progress
- **Done:** Phases 1–4, then the 2026-12-09 redesign (one history, schema v10, side panel, new input row with an always-visible send, see-through header wave, tap-the-bubble replay). The full suite passes (634). New tests are in:
  - `chat_session_test`
  - `chat_repository_test`
  - `schema_migration_test` (v8 → v9, v9 → v10)
  - `lai_controller_test` (FR-1, FR-2, FR-4)
  - `assistant_bubble_controller_test` (FR-5)
  - `lai_history_screen_test` (FR-1, FR-4, FR-6, FR-7, NF-07)
  - `lai_screen_test` (send stays, bubble replay, chat under the wave)
- **In progress:** none. Nothing is committed yet.
- **Remaining:** Phase 5: the `alalay-acceptance-check` run and the user's phone check.

## Next recommended action
Run `alalay-acceptance-check`, then the phone check: the update keeps old chats; ☰ opens the panel with a circle from the icon; Bagong usapan; continue; ⋯ → Burahin; a Library message shows in the chat with an Abiso tag; send stays after sending; messages scroll under the wave; tapping Lai's newest bubble goes slower, stop, again.

Test note: what other screens say is now saved to the chat in a DB transaction. A widget test that makes a screen speak must end with `settle(tester)`, or `database.close()` in tearDown waits forever on the half-done transaction (seen in `basahin_screen_test`).

## Decisions
- 2026-12-08 (user): approved; full-screen history; empty chat after idle; lists named Usapan / Abiso.
- 2026-12-07 (user): a new session starts on Reset or after 30 minutes idle; keep the last 30 sessions per kind; separate Lai and app histories; a hamburger replaces the top-right icon.

## Blockers and open questions
None.

## Files touched
- New:
  - `lib/models/chat_session.dart`
  - `lib/controllers/chat_history_controller.dart`
  - `lib/views/screens/lai_history/lai_history_screen.dart`
  - tests: `chat_session_test`, `lai_history_screen_test`
- Changed:
  - `schema.dart` (v9)
  - `chat_repository.dart`
  - `lai_message.dart`
  - `lai_controller.dart`
  - `assistant_bubble_controller.dart`
  - `spoken_reply_mixin.dart` (`captionLogged`)
  - `app.dart`, `app_routes.dart`
  - `lai_screen.dart` (☰), `main_shell.dart` (`resumeChat`)
  - `alalay_icons.dart` (menu, trash)
  - `strings_fil.dart`, `reply_templates.dart`, `app_config.dart`
  - `CLAUDE.md`

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
