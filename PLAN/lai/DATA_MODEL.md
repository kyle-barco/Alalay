# Lai chat: data model

| | |
|---|---|
| **Schema version** | 6 → 7 (`Schema.version` in [schema.dart](../../lib/services/database/schema.dart)) |
| **Last updated** | 2026-12-02 |

## Entities

| Table / model | Change | Notes |
|---|---|---|
| `chat_messages` / [`LaiMessage`](../../lib/models/lai_message.dart) | new | The Lai conversation, newest 100 kept |

## Fields

| Table | Column | SQL type | Dart type | Null | Default | Constraint |
|---|---|---|---|---|---|---|
| chat_messages | id | INTEGER | int? | no | autoincrement | primary key |
| chat_messages | kind | TEXT | LaiMessageKind | no | | `user`, `reply`, `guard`, `saved`, `ask` |
| chat_messages | text | TEXT | String | no | | not empty, ≤ 2000, no dose |
| chat_messages | at | INTEGER (ms epoch) | DateTime | no | | |
| chat_messages | saved_category | TEXT | MemoryCategory? | yes | | memory category of a confirmed save |
| chat_messages | fallback | INTEGER 0/1 | bool | no | 0 | answered by rules while Gemini was wanted |
| chat_messages | failed | INTEGER 0/1 | bool | no | 0 | Lai could not answer; "Subukan ulit" shown |

## Relationships
None. No foreign key: deleting a memory never breaks the chat, and the chat only stores the saved memory's category.

## Migration
`if (oldVersion < 7)` creates the table; no existing data changes. Fresh installs get it from `_createTables`. Tested in `schema_migration_test.dart`.

## Data flow
`LaiController._add` → `ChatRepository.insert` (validate, insert, prune to `AppConfig.chatHistoryLimit`). Loaded with `recent()` when the controller starts. Cleared by "Bagong usapan" (after Oo) and by `eraseAllData` (in `Schema.allTables`).

## API contract
Gemini REST `POST /v1beta/models/{AppConfig.geminiModel}:generateContent`, header `x-goog-api-key`. Body: `systemInstruction`, `contents` (user/model turns), `generationConfig` (temperature, plus `responseMimeType` + `responseSchema` for intent and document calls). Reply: `candidates[0].content.parts[].text`. Names are masked as `[PANGALANn]` before sending.

## Safety checks
- No dose column. Text passes through `LaiMessage.safe`, which blanks `dosePattern` matches, and `validate()` rejects any left.
- Stored only in the SQLCipher database on the phone (NF-09).
