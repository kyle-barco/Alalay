# Setup split: data model

| | |
|---|---|
| **Schema version** | current 7 → proposed 8 (`Schema.version` in [schema.dart](../../lib/services/database/schema.dart)) |
| **Last updated** | 2026-12-06 |

## Entities

| Table / model | Change | Notes |
|---|---|---|
| `settings` / `AppSettings` | add column | Records which Home setup tasks are finished |

## Fields

| Table | Column | SQL type | Dart type | Null | Default | Constraint |
|---|---|---|---|---|---|---|
| settings | `setup_tasks_done` | TEXT | `Set<SetupTask>` | no | `''` | Comma list of `SetupTask.name`. Unknown names are ignored on read. |

`enum SetupTask { medicines, family, practice, phoneLock }` is defined in `lib/models/app_settings.dart`. The enum order is the card order.

## Migration
```dart
if (oldVersion < 8) {
  await db.execute(
    "ALTER TABLE settings ADD COLUMN setup_tasks_done TEXT NOT NULL DEFAULT ''");
  // Old Setup already collected all four tasks.
  await db.execute(
    "UPDATE settings SET setup_tasks_done = 'medicines,family,practice,phoneLock' "
    "WHERE setup_done = 1");
}
```
Add the same column to `onCreate`. Add a v7→v8 case to the schema migration test.

## Data flow
- **Write:** `SetupTaskController.complete(task)` → `SettingsController.update(copyWith(setupTasksDone: …))` → `SettingsRepository`.
- **Read:** `SetupTaskController.nextTask` / `doneCount` ← `SettingsController.settings`. The Home view watches `SetupTaskController`.
- **Reset:** `eraseAllData()` deletes the settings row, so the default `''` comes back.

## Safety checks
- [ ] No dose column or dose text anywhere (`dosePattern` still enforced)
- [ ] Dates as INTEGER ms, booleans 0/1, via `DbCodec` (no new dates or booleans)
- [ ] `SettingsRepository.eraseAllData()` / `Schema.allTables` order still correct (no new table)
