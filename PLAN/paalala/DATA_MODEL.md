# Paalala: data model

| | |
|---|---|
| **Schema version** | 2 → **3** (`Schema.version` in [schema.dart](../../lib/services/database/schema.dart)) |
| **Last updated** | 2026-11-25 |

The `reminders` and `reminder_responses` tables already cover PA-01–PA-06 and PA-08–PA-09 with no change. The **only** schema change is two settings columns for PA-07. If the user decides (PRD open question 1) to hard-code 19:00 / 08:00 for now, skip this file's migration and keep the schema at v2.

## Entities

| Table / model | Change | Notes |
|---|---|---|
| `settings` / [AppSettings](../../lib/models/app_settings.dart) | add 2 columns | PA-07 times; mirrors the existing `practice_time` `'HH:mm'` pattern |
| `reminders` / [Reminder](../../lib/models/reminder.dart) | none | `notification_id` is the base for alarm IDs `base * 10 + attempt` |
| `reminder_responses` / [ReminderResponse](../../lib/models/reminder_response.dart) | none | One row per answer, including `none` when reconciled as missed |
| `memories` / Memory | none | "Oo" to medicine writes `category = 'medicine_log'`, `source = 'paalala'` (both already allowed by CHECK) |

## Fields

| Table | Column | SQL type | Dart type | Null | Default | Constraint |
|---|---|---|---|---|---|---|
| settings | `date_reminder_evening` | TEXT | `int eveningHour, eveningMinute` | NOT NULL | `'19:00'` | `HH:mm` (validated in `AppSettings.validate()`) |
| settings | `date_reminder_morning` | TEXT | `int morningHour, morningMinute` | NOT NULL | `'08:00'` | `HH:mm` |

## Relationships (unchanged, shown for context)

```mermaid
erDiagram
    medicines ||--o{ reminders : "linked_medicine_id (SET NULL)"
    memories ||--o{ reminders : "linked_memory_id (SET NULL)"
    reminders ||--o{ reminder_responses : "reminder_id (CASCADE)"
```

## Migration

```dart
// Schema.onUpgrade, after the existing `if (oldVersion < 2)` block:
if (oldVersion < 3) {
  await db.execute("ALTER TABLE settings ADD COLUMN date_reminder_evening TEXT NOT NULL DEFAULT '19:00'");
  await db.execute("ALTER TABLE settings ADD COLUMN date_reminder_morning TEXT NOT NULL DEFAULT '08:00'");
}
```
Also add both columns to the `settings` CREATE in `_createV2` (rename it, or add a `_createV3` that onCreate calls), and set `version = 3`. **Keeps data**: an `ALTER ... ADD COLUMN` with a default is non-destructive. Add a v2 → v3 case to `test/services/database/schema_migration_test.dart`.

## Data flow
- **Write:** `ProfileController` → `SettingsController.setDateReminderTimes()` → `SettingsRepository`.
- **Read:** `BasahinController.acceptDateOffer()` (and later the Chatbot, CH-07) reads `SettingsController.settings` to build the evening-before + morning-of `Reminder` pair.

## Safety checks
- [ ] No dose column or dose text anywhere (`dosePattern` still enforced in `Reminder.validate()`)
- [ ] Times as `'HH:mm'` TEXT like `practice_time`; dates stay INTEGER ms via `DbCodec`
- [ ] `Schema.allTables` order unchanged (no new table)
