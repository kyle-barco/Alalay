# Lai session history: data model

| | |
|---|---|
| **Schema version** | 8 → 9 → 10 → 11 (`Schema.version` in [schema.dart](../../lib/services/database/schema.dart)) |
| **Last updated** | 2026-12-09 |

## Entities

| Table / model | Change | Notes |
|---|---|---|
| `chat_sessions` / `ChatSession` (new, `lib/models/chat_session.dart`) | new | One conversation: a Lai chat, or a stretch of app messages |
| `chat_messages` / [`LaiMessage`](../../lib/models/lai_message.dart) | add `session_id` (v9), `notice` (v10) | Each message belongs to one session; `notice` = 1 for what Lai said on another screen |

## Fields

| Table | Column | SQL type | Dart type | Null | Default | Constraint |
|---|---|---|---|---|---|---|
| chat_sessions | id | INTEGER | int? | no | autoincrement | primary key |
| chat_sessions | kind | TEXT | ChatSessionKind | no | | `lai`; `assistant` only in v9 rows, none after v10 |
| chat_sessions | title | TEXT | String? | yes | | ≤ 80 chars, no dose; Lai: first user message, shortened; assistant: null (the screen shows the date) |
| chat_sessions | started_at | INTEGER (ms) | DateTime | no | | |
| chat_sessions | last_at | INTEGER (ms) | DateTime | no | | ≥ started_at |
| chat_sessions | pinned | INTEGER (0/1) | bool | no | 0 | v11; never pruned |
| chat_sessions | archived | INTEGER (0/1) | bool | no | 0 | v11; folded in the panel, not resumed |
| chat_messages | session_id | INTEGER | int? | yes (migration only; always set for new rows) | | references chat_sessions.id |

Index: `CREATE INDEX idx_chat_messages_session ON chat_messages(session_id, id)`.

`ChatSession` has `validate()`, `copyWith()`, `toMap()` and `fromMap()` (dates via `DbCodec`). `ChatSessionKind` is in the same file.

## Relationships
`chat_messages.session_id → chat_sessions.id`, one session to many messages. There is no SQL foreign key (the app does not turn on foreign keys); `ChatRepository.deleteSession` removes the messages and then the session in one transaction.

## Migration
`if (oldVersion < 9)`:
1. `CREATE TABLE chat_sessions`.
2. `ALTER TABLE chat_messages ADD COLUMN session_id INTEGER`, then create the index.
3. If `chat_messages` has rows, insert one `lai` session (`started_at` = min `at`, `last_at` = max `at`, title = first `user` message shortened) and `UPDATE chat_messages SET session_id = <it>`.

Today's chat therefore shows up as one Lai session, and nothing is lost. Fresh installs get both tables from `_createTables`. Tested in `schema_migration_test.dart` (v8 with messages → v9 keeps them in one session; v8 empty → v9 has no sessions).

`if (oldVersion < 10)` (2026-12-09, one history):
1. `ALTER TABLE chat_messages ADD COLUMN notice INTEGER NOT NULL DEFAULT 0` (only when the table came from v7+; fresh v9 tables get it from the create).
2. `UPDATE chat_messages SET notice = 1 WHERE session_id IN (SELECT id FROM chat_sessions WHERE kind = 'assistant')`.
3. `UPDATE chat_sessions SET kind = 'lai'`.

Tested: v9 with both kinds → v10 has one kind and the old Abiso messages are notices.

`if (oldVersion < 11 && oldVersion >= 9)` (2026-12-09, pin and archive): `ALTER TABLE chat_sessions ADD COLUMN pinned INTEGER NOT NULL DEFAULT 0` and the same for `archived` (from before v9 the table is created with both). Tested in the same migration test: every chat starts unpinned and not archived.

## Data flow
- **Lai:** `LaiController._add`. If there is no current session, or its `last_at` is older than `AppConfig.sessionIdle`, it calls `ChatRepository.startSession(at)`. Then `insert(message)` (with its `sessionId`) updates the session's `last_at` (and its title on the first user message), and prunes the session to 100 messages and all sessions to the newest `AppConfig.sessionKeep`.
- **Abiso (v10):** `AssistantBubbleController`, when a new floating message is shown, calls `LaiController.addNotice(text)`. That adds a `reply` message with `notice = 1` to the current Lai session through `_add`, under the same idle rule. `logAssistant` is gone.
- **History:** `ChatHistoryController` uses `sessions()` (newest first, with the message count) and `messages(sessionId)`, and calls `deleteSession(id)` after Oo.
- **Erase:** `chat_sessions` is added to `Schema.allTables` after `chat_messages` (children first), so `eraseAllData` clears both.

## API contract
No change to the Gemini request. Context turns now come from the open session only (`AppConfig.chatContextTurns`). `promptVersion` is unchanged because the prompts don't change.

## Safety checks
- No dose column. Titles are cut from text that `LaiMessage.safe` has already blanked, and `ChatSession.validate()` rejects `dosePattern`.
- Data is stored only in the SQLCipher database (NF-09). Assistant messages are the captions already shown on screen; no audio is stored.
