# Plan: Feature-by-feature planning system
**Date**: 2026-11-25  
**Status**: Executed


## Context

Alalay has a strict MVC Flutter codebase, a full PRD with requirement IDs (in `.claude/skills/alalay-acceptance-check/references/prd-requirements.md`), a 7-phase sprint plan and an acceptance-check skill. Planning docs are scattered: one dated file in `PLAN/`, nothing per feature. The user wants a repeatable per-feature folder (modeled on the screenshot's `PLAN/<feature>/PRD.md …`) that Claude Code follows across sessions. Docs only: no changes to `lib/`, `test/`, `android/`.

Findings that shape the design:
- **The PRD is the source of truth for requirements.** Feature docs must cite IDs (`PA-01`, `CC-03` …), never restate them. That covers the "don't duplicate" and "don't invent" rules.
- **Code status vs PRD:** Setup, Basahin, Library (Mga Alaala), Home and Profile are built and tested. Lai (chatbot), Paalala, Sanayin and Researcher are `ComingSoonScreen` stubs. Reminder/practice models and repositories already exist.
- **Conflict to flag, not fix:** a Pamilya tab ("family messaging") exists in code, but the PRD §12 non-goals exclude "sharing data with family members". I'll list it as *Deferred: open question*.
- **Naming drift:** code says Lai/Library, the PRD says Chatbot/Mga Alaala. The index maps the two.
- Existing skills already cover MVC (`alalay-mvc`), voice/safety (`alalay-safety-and-voice`), phase verification (`alalay-acceptance-check`) and reminders (`flutter-android-reminders`). Templates point to them instead of copying their rules.
- The memory rule says every plan goes in `PLAN/<date>-<slug>.md`. I'll keep that for one-off, non-feature tasks and add feature folders next to it.

## Final structure

```
PLAN/
├── README.md                      index + workflow + conventions
├── _templates/
│   ├── PRD.md
│   ├── IMPLEMENTATION_PLAN.md
│   ├── ACCEPTANCE_CRITERIA.md
│   ├── ARCHITECTURE.md            optional
│   ├── DATA_MODEL.md              optional (replaces ERD.md)
│   └── AI_HANDOFF.md              (replaces CURSOR_HANDOFF.md; tool-neutral)
├── paalala/                       sample feature plan
│   ├── PRD.md
│   ├── IMPLEMENTATION_PLAN.md
│   ├── ACCEPTANCE_CRITERIA.md
│   ├── ARCHITECTURE.md
│   └── AI_HANDOFF.md
├── 2026-11-25-create-claude-md.md         (existing; one-off task plans stay dated)
└── 2026-11-25-feature-planning-system.md  (this plan, per memory rule)
```

Dropped from the screenshot: a per-feature `README.md` (the central index plus AI_HANDOFF do that job).

## Document tiers (when each file is required)

| Tier | When | Files |
|---|---|---|
| **S: small** | Bug fix, copy change, one-layer tweak, under ~1 day | No folder. A dated `PLAN/<date>-<slug>.md` if a plan is needed at all |
| **M: standard** | New screen/flow or a PRD module touching 2+ layers | PRD, IMPLEMENTATION_PLAN, ACCEPTANCE_CRITERIA, AI_HANDOFF |
| **L: large** | Also adds a service/plugin, background work, or cross-module wiring | M + ARCHITECTURE |
| **+ data** | Any schema/table/column change, new model, or external API contract | add DATA_MODEL (any tier) |

Each doc has one job, so nothing is duplicated:
- **PRD**: *why and what*. Cites PRD IDs, user stories, scope/out-of-scope, constraints, open questions, and assumptions marked `ASSUMPTION:`.
- **IMPLEMENTATION_PLAN**: *how and in what order*. Phases follow the layer order model → repository → service → controller → view → wiring. Each phase lists files, tasks as checkboxes, depends-on, its tests and a status (`Not Started / In Progress / Completed / Blocked`).
- **ACCEPTANCE_CRITERIA**: *done when*. A table of PRD IDs with criteria quoted verbatim from the PRD (the only allowed quote, because the exact wording is what the panel tests), feature-specific edge cases and error cases, UI/a11y checks (64 dp, text scale 2.2×, caption + vibration, "po"), and a Definition of Done that ends with running the `alalay-acceptance-check` skill.
- **ARCHITECTURE**: MVC responsibilities table, a mermaid sequence diagram for the main flow, provider wiring in `app.dart`, routes, and lock-scope implications.
- **DATA_MODEL**: entities/fields/types, a mermaid ER diagram, the migration (`schema.dart` `_version` bump), and the no-dose check.
- **AI_HANDOFF**: the *living* doc. Status snapshot, next recommended action, decisions log, blockers, files touched, validation commands. Updated at the end of every session. It doesn't restate the plan, it points to the phase/task number.

## PLAN/README.md contents

1. How it works (tiers table above, one paragraph per doc).
2. **Feature index**: one row per PRD module with code name, PRD IDs, phase, status, and a link to its folder (or "no plan yet"). The initial rows come from code plus the PRD phase table. Built features show "Built, acceptance check pending", not "Completed", because nothing has verified them yet:
   - Setup and skeleton (SU, CC-06, P1): built
   - Home (HO): built
   - Basahin (BA, P2/P3): built offline; BA-06 pending P3
   - Mga Alaala / Library (MA, P2): built
   - Settings / Profile (SE): built
   - Chatbot / Lai (CH, P3): planned, blocked on Firebase setup
   - Paalala (PA, P4): **planning** → `paalala/`
   - Sanayin (SA, P4): planned
   - Researcher (RE, P5): planned
   - Pamilya: deferred, conflicts with PRD §12 non-goal; needs group decision
   - BA-11 scam check, CH-13 Pakinggan: deferred (needs assessment)
3. **Workflow** (the 9 steps from the request, each mapped to a concrete action/skill): Discovery → Planning (copy templates, pick tier) → Requirements review (**user approves PRD+AC before code**, status `Approved`) → Architecture → Breakdown → Implementation (one phase at a time, `alalay-mvc`, `alalay-safety-and-voice`, `tdd`) → Validation (`dart format`, `flutter analyze`, `flutter test`, architecture test) → Doc updates (tick tasks only after tests pass; update AI_HANDOFF) → Completion review (`alalay-acceptance-check`, stop for the phone check, flip index status).
4. **Agent rules** (the request's list, compressed to about 10 bullets).
5. **Conventions:** folder = kebab-case PRD module name in Filipino as used in code (`paalala`, `sanayin`, `lai`, `researcher`); file names UPPER_SNAKE `.md`; plan status header `Draft | Approved | In Progress | Done | Deferred`; dates ISO; requirement refs always by PRD ID; code refs as relative links `lib/...:line`.

## Templates (`PLAN/_templates/`)

Each one is short: headings, a 1-line hint per section in `<!-- -->` comments, and a status header block (`Status`, `Owner`, `PRD IDs`, `Last updated`). Templates link to existing sources (PRD file, CLAUDE.md, skills) rather than restating rules. Target is under ~60 lines each.

## Sample plan: `PLAN/paalala/`

Why Paalala: it's the next real PRD module (P4), its requirements are fully specified (PA-01–PA-09), it's large enough to show the L tier with ARCHITECTURE, and it shows **omitting DATA_MODEL** (the `reminders`/`reminder_responses` tables already exist). That only holds if schema review confirms no column change; if one is needed I'll add DATA_MODEL instead.

Before writing it I'll read: `lib/models/reminder.dart`, `reminder_response.dart`, `lib/repositories/reminder_repository.dart`, `lib/services/database/schema.dart`, `lib/app.dart`, `pubspec.yaml` (is `flutter_local_notifications`/`timezone` installed?), `android/app/src/main/AndroidManifest.xml`, `lib/controllers/home_controller.dart` (HO-02 next reminder), and the `flutter-android-reminders` skill. Every task cites real files. Anything unknown goes in as `ASSUMPTION:` or an open question. Status is `Draft` (awaiting approval), and every phase is `Not Started`. This complies with CLAUDE.md's "do not implement Sprint 2 stubs without a separate planning step": the sample *is* that planning step, and nothing gets implemented.

## CLAUDE.md integration (minimal edits)

- Add a `## Feature planning` section of about 12 lines near "AI agent workflow": point to `PLAN/README.md`, and give the tier rule, "read `PLAN/<feature>/AI_HANDOFF.md` first when resuming", "no code for an M/L feature until its PRD + AC are `Approved`", "update IMPLEMENTATION_PLAN checkboxes + AI_HANDOFF before ending a session", "requirements cite PRD IDs from the acceptance-check skill's `prd-requirements.md`".
- In "Sprint 2 stubs", change "separate planning step" to link `PLAN/README.md`.
- Leave everything else alone. (Stale "Sprint 2" naming vs PRD phases: I'll note it in my final message rather than rewrite it.)

## Memory update

Update `feedback_plan_folder.md`: feature work goes in `PLAN/<feature>/` per `PLAN/README.md`, one-off task plans stay `PLAN/<date>-<slug>.md`. Update its MEMORY.md line to match.

## Execution order

1. `PLAN/_templates/*` (6 files)
2. `PLAN/README.md`
3. Read the Paalala-related files, then write `PLAN/paalala/*` (5 files)
4. Edit `CLAUDE.md`
5. Save this plan as `PLAN/2026-11-25-feature-planning-system.md`
6. Update the memory file and its index line

## Verification

- `find PLAN -type f | sort`: the tree matches the structure above.
- A link check: a short bash/grep loop over `PLAN/**/*.md` and `CLAUDE.md` that extracts relative `](path)` targets and tests that each file exists.
- `git status --porcelain`: only `PLAN/` and `CLAUDE.md` changed (plus the pre-existing `android/` modifications, untouched). No `lib/`, `test/` or `pubspec` diffs.
- Consistency read-through: every PRD ID in `paalala/` exists in `prd-requirements.md` (grep each `PA-\d\d`/`CC-\d\d`), the README index links resolve, and template section names match the sample's.
- No `flutter test` is needed, since no Dart changes. I'll say so in the final report.

## Execution note

Schema review found PA-07 needs two `settings` columns, so `paalala/DATA_MODEL.md` was created (schema v2 → v3 proposal) instead of omitted.
