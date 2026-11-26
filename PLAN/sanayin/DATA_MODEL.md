# Sanayin: data model

| | |
|---|---|
| **Schema version** | 3 → 4 (`Schema.version` in [schema.dart](../../lib/services/database/schema.dart)) |
| **Last updated** | 2026-11-26 |

## Entities

| Table / model | Change | Notes |
|---|---|---|
| `practice_items` | none | Already holds source, question, keywords, box, next_due, retired |
| `practice_logs` | add column `box` | SA-09 needs date, box and result; today it stores only date and result |
| `PracticeLog` | add `box` | `toMap/fromMap`, constructor, `addLog` return value |

## Fields

| Table | Column | SQL type | Dart type | Null | Default | Constraint |
|---|---|---|---|---|---|---|
| `practice_logs` | `box` | INTEGER | `int` | NOT NULL | 1 | `CHECK (box BETWEEN 1 AND 5)` |

`box` is the item's box **when asked** (before the answer moves it). ASSUMPTION: "box" in SA-09 means the box at question time.

## Relationships

```mermaid
erDiagram
    PRACTICE_ITEMS ||--o{ PRACTICE_LOGS : "asked in"
    MEMORIES ||--o{ PRACTICE_ITEMS : "source_id (no FK)"
```

## Migration
- `onCreate`: add `box` to the `practice_logs` CREATE TABLE.
- `onUpgrade`: `if (oldVersion < 4) ALTER TABLE practice_logs ADD COLUMN box INTEGER NOT NULL DEFAULT 1;` SQLite allows a NOT NULL ADD COLUMN with a default; keep existing rows. Check `Schema.onUpgrade` (it currently uses an `if / else if` chain at lines 66 and 79) so that a v1 or v2 database also reaches v4; convert to sequential `if (oldVersion < N)` steps if needed.
- A table CHECK cannot be added by ALTER; ASSUMPTION: validate `box` 1–5 in `PracticeLog.validate()` instead.
- Add cases to `test/services/database/schema_migration_test.dart` (v3 → v4 keeps rows, defaults to 1; fresh v4 has the column).

## Data flow
- Write: `SanayinController` → `PracticeRepository.addLog(PracticeLog(box: item.box, …))` inside the same transaction as `PracticeRepository.update(item)`.
- Read: `allLogs()` (Researcher CSV, later feature) and `logsSince()` (Home, unchanged).

## Safety checks
- [ ] No dose column or dose text anywhere (`dosePattern` still enforced; question templates never include dose text)
- [ ] Dates as INTEGER ms, booleans 0/1, via `DbCodec`
- [ ] `SettingsRepository.eraseAllData()` / `Schema.allTables` order still correct (`practice_logs` before `practice_items`, unchanged)
