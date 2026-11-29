# Brand + dark theme: data model

| Table | Column | Type | Default | Notes |
|---|---|---|---|---|
| `settings` | `theme_mode` | TEXT NOT NULL | `'system'` | `AppThemeMode.dbValue`: `system`, `light`, `dark`. Unknown values read as `system`. |

**Migration v5 → v6:** `ALTER TABLE settings ADD COLUMN theme_mode TEXT NOT NULL DEFAULT 'system'`. Keeps all data. `onCreate` has the same column.

**No-dose check:** no dose field added.
