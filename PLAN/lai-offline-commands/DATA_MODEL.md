# Lai Offline Command Engine: data model

| | |
|---|---|
| **Schema version** | 11 → 12 (`Schema.version` in [schema.dart](../../lib/services/database/schema.dart)) |
| **Last updated** | 2026-12-11 |

## Entities

| Table / model | Change | Notes |
|---|---|---|
| `settings` / `AppSettings` | Add column `wake_word_enabled` | Persists whether local wake-word monitoring ("Lai") is active. Default `0` (`false`). |
| `OfflineCommandMatch`, `CommandContext`, `AppCommandIntent` | New pure-Dart models (`lib/models/offline_command.dart`) | In-memory only (not persisted in SQLite). |

## Fields

| Table | Column | SQL type | Dart type | Null | Default | Constraint |
|---|---|---|---|---|---|---|
| `settings` | `wake_word_enabled` | `INTEGER` | `bool` (via `DbCodec`) | NOT NULL | `0` (`false`) | `0` or `1` |

## Relationships

```mermaid
erDiagram
    SETTINGS {
        int id PK
        real text_size
        real speech_rate
        real volume
        text theme_mode
        int wake_word_enabled
    }
```

## Migration

- Bump `Schema.version` from `11` to `12` in [schema.dart](../../lib/services/database/schema.dart).
- In `Schema.onUpgrade`:
  ```dart
  if (oldVersion < 12) {
    // Lai offline wake-word monitoring toggle (default off). Keeps all data.
    await db.execute(
      'ALTER TABLE $settings ADD COLUMN wake_word_enabled INTEGER NOT NULL '
      'DEFAULT 0',
    );
  }
  ```
- Add `wake_word_enabled INTEGER NOT NULL DEFAULT 0` to `_createTables` for fresh installs.
- Add a v11 → v12 migration test in `test/services/database/schema_migration_test.dart`.

## Data flow

`SettingsRepository.load()/save()` ↔ `AppSettings.wakeWordEnabled` ↔ `SettingsController.setWakeWordEnabled()` ↔ `ProfileController` / `SettingsScreen` switch & `LaiController` wake-word coordinator.

## API contract

None — all offline commands, wake-word monitoring, and settings persistence are 100% local on the device.

## Safety checks

- [x] No dose column or dose text anywhere (`dosePattern` still enforced)
- [x] Booleans stored as `INTEGER` `0`/`1` via `DbCodec`
- [x] `SettingsRepository.eraseAllData()` / `Schema.allTables` order unchanged and still wipes `settings`
