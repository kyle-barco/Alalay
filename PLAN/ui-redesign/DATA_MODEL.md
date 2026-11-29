# UI redesign v2: data model

One change. Schema v4 to v5:

- `settings.senior_name TEXT NULL`: what Lai calls the senior ("Lola Rosa"). Shown on Home, Profile and Sanayin. `AppSettings.seniorName`, at most 40 characters (`validate()`), `DbCodec.emptyToNull` on write. Setup stores the name it already asks for. The name is also kept in `namesToMask`, so it is still replaced by `[PANGALAN]` before any AI call.
- Migration: `ALTER TABLE settings ADD COLUMN senior_name TEXT` (keeps all data); `_createTables` has the column for fresh installs. Covered by `schema_migration_test.dart`.
- No dose field was added anywhere. No other table changed.

New read-only queries (no schema change): `ReminderRepository.forDay`, `upcomingDates`, `history`, `pendingBetween`.
