# <Feature name>: architecture

<!-- Optional. Create only for tier L (new service/plugin, background work, or
     cross-module wiring). For tier M, put a short "Architecture notes" line in
     each IMPLEMENTATION_PLAN phase instead. Layer rules themselves live in
     CLAUDE.md and the alalay-mvc skill; don't repeat them, just apply them. -->

| | |
|---|---|
| **Last updated** | YYYY-MM-DD |

## Components

| Layer | Class | File | New / existing | Responsibility |
|---|---|---|---|---|
| Model | | `lib/models/` | | |
| Repository | | `lib/repositories/` | | |
| Service | | `lib/services/` | | |
| Controller | | `lib/controllers/` | | |
| View | | `lib/views/screens/<feature>/` | | |

## Main flow

```mermaid
sequenceDiagram
    actor Senior
    participant View
    participant Controller
    participant Repository
    Senior->>View: tap / voice
    View->>Controller: context.read<T>().action()
    Controller->>Repository: validate + write
    Controller-->>View: notifyListeners / safeNotify
```

## State
<!-- Controller fields the view watches, and the states they move through. -->

## DI wiring (`lib/app.dart`)
<!-- Exact provider lines to add, and where (services → repositories → controllers). -->

## Navigation
<!-- Routes added/changed in lib/routes/app_routes.dart; any navigatorKey use. -->

## External / platform integration
<!-- Plugins, Android manifest, platform channels, Gemini. Note privacy (CC-06, NF-10) and lock scope. -->

## Decisions
<!-- Architectural choices with one-line reasons. Record later changes in AI_HANDOFF.md → Decisions. -->
