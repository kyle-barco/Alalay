# <Feature name>: data model

<!-- Optional. Create only when the feature adds or changes a table, column,
     model, or an external API contract (e.g. a Gemini JSON schema). If the
     existing schema already covers the feature, omit this file and say so in PRD.md. -->

| | |
|---|---|
| **Schema version** | current N → proposed N+1 (`Schema.version` in [schema.dart](../../lib/services/database/schema.dart)) |
| **Last updated** | YYYY-MM-DD |

## Entities

| Table / model | Change | Notes |
|---|---|---|
| | new / add column / none | |

## Fields

| Table | Column | SQL type | Dart type | Null | Default | Constraint |
|---|---|---|---|---|---|---|
| | | INTEGER (ms epoch) / TEXT / REAL | | | | |

## Relationships

```mermaid
erDiagram
    PARENT ||--o{ CHILD : has
```

## Migration
<!-- The `if (oldVersion < N+1)` step for Schema.onUpgrade, plus the matching onCreate change.
     From v2 on, migrations must keep data. Add a case to test/services/database/schema_migration_test.dart. -->

## Data flow
<!-- Who writes and who reads each new field (repository → controller → view). -->

## API contract
<!-- Only for external calls: request fields sent (data minimization, NF-10) and response schema. -->

## Safety checks
- [ ] No dose column or dose text anywhere (`dosePattern` still enforced)
- [ ] Dates as INTEGER ms, booleans 0/1, via `DbCodec`
- [ ] `SettingsRepository.eraseAllData()` / `Schema.allTables` order still correct
