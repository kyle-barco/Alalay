# Lai session history: implementation plan

| | |
|---|---|
| **Status** | In Progress (Phases 1–4 built; acceptance check and phone check open) |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 1 starts |
| **Last updated** | 2026-12-08 |

> **Deviations, 2026-12-09:** the history screen keeps the header to the title only, and "Bagong usapan" is pinned at the bottom, so the list has room at 2.2× text. The delete button sits beside each row (not inside `ListRow`, which hides its children from TalkBack). `ChatRepository.clear()`/`recent()` were removed; tests read sessions instead. A Lai reply said on the Lai page no longer floats later on another screen (found while testing the history screen).

## Phase overview

| # | Phase | Status | Depends on | IDs |
|---|---|---|---|---|
| 1 | Model, schema v9, migration | Completed | none | NF-09 |
| 2 | Repository sessions | Completed | 1 | FR-2, FR-3, FR-6 |
| 3 | LaiController sessions + bubble logging | Completed | 2 | FR-1, FR-2, FR-4, FR-5 |
| 4 | ChatHistoryController + history screen + ☰ | Completed | 3 | FR-6, FR-7, CC-03, NF-07 |
| 5 | Docs, acceptance check | In progress | 4 | all |

## Phase 1: model, schema v9, migration
- 1.1 `lib/models/chat_session.dart`: `ChatSessionKind { lai, assistant }` and `ChatSession` (validate/copyWith/toMap/fromMap). Test in `test/models/chat_session_test.dart`.
- 1.2 `LaiMessage` gains `sessionId` (map key `session_id`); update its tests.
- 1.3 `schema.dart`: `chatSessions` table, `session_id` column and index, `version = 9`, the `oldVersion < 9` block, and `allTables` order. Test in `schema_migration_test.dart`.
- 1.4 `AppConfig.sessionIdle = 30 min` and `AppConfig.sessionKeep = 30`; `chatHistoryLimit` becomes the per-session cap.

## Phase 2: repository
- 2.1 `ChatRepository`: `startSession(kind, at)`, `current(kind)` (newest session), `sessions(kind)`, `messages(sessionId)`, `insert(message)` (updates `last_at`/title, prunes the session), `logAssistant(text, at)`, `deleteSession(id)` (transaction), and `_pruneSessions(kind)`.
- 2.2 Remove `clear()` once nothing calls it; "Burahin lahat" already clears every table.
- 2.3 `test/repositories/chat_repository_test.dart`.

## Phase 3: controllers
- 3.1 `LaiController`: `_sessionId`. `_loadHistory` loads the newest Lai session if it isn't idle; otherwise the chat starts empty. `_add` rolls over on idle. Add `startNewSession()` (replaces `askClearChat`), `openSession(id)` and `forget()`, which resets the session.
- 3.2 `AssistantBubbleController`: new optional `ChatRepository` dependency. When a non-Lai source raises a new caption (new serial, text different from the last one logged), call `logAssistant`. Wire it in `app.dart`.
- 3.3 Tests: rollover with `FixedClock`, continue, new session, Gemini context only from the open session (FakeAiService records the turns), and assistant logging without duplicates.

## Phase 4: history UI
- 4.1 `AlalayGlyph.menu` (three lines).
- 4.2 `lib/controllers/chat_history_controller.dart`: `kind`, `sessions`, `load()`, `select(kind)`, `open(session)` (a Lai session goes to `LaiController.openSession`; an assistant session loads messages read-only), and `askDelete(session)` through the confirm flow (`SpokenReplyMixin`, `ReplyTemplates.confirmDeleteSession` / `sessionDeleted`).
- 4.3 `lib/views/screens/lai_history/lai_history_screen.dart` (route `/lai-history`):
  - `PageHeader` with back, and a "Bagong usapan" `BigActionButton`.
  - `PillSegments` [Usapan, Abiso].
  - `ListCard` rows showing the title, then "Ngayon, 11:15 PM" and the message count, each with a delete icon.
  - An empty state and `PinnedConfirm` for the delete.
  - The read-only Abiso transcript is the same screen with a `sessionId` argument.
- 4.4 Lai page header: `HeaderDisc(AlalayGlyph.menu)` pushes `/lai-history`. Strings go in `StringsFil` / `ReplyTemplates`.
- 4.5 Widget tests: ☰ opens the history; new chat; open and continue; delete with Oo; 2.2× text.

## Phase 5: close
- 5.1 CLAUDE.md: schema v9 table list, the `/lai-history` route, and the widget table if anything is shared.
- 5.2 Run the `alalay-acceptance-check` skill; update AI_HANDOFF.md and README.md.
