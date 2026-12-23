# PLAN: feature planning for Alalay

Every feature gets planned before it gets built, and the plan stays in the repo, so any developer or AI agent can pick up the work without the original conversation.

**Requirements live in one place:** the PRD table at
[`.claude/skills/alalay-acceptance-check/references/prd-requirements.md`](../.claude/skills/alalay-acceptance-check/references/prd-requirements.md).
Feature docs cite its IDs (`PA-01`, `CC-03` …) instead of rewriting them.
**Coding rules live in** [CLAUDE.md](../CLAUDE.md) and the `alalay-mvc` / `alalay-safety-and-voice` skills. Feature docs apply those rules and don't copy them.

---

## Layout

```
PLAN/
├── README.md               this file: index, workflow, conventions
├── _templates/             copy these to start a feature
├── <feature>/              one folder per feature (see tiers)
└── YYYY-MM-DD-<slug>.md    one-off plans for small or non-feature tasks
```

## Document tiers

Pick the smallest tier that fits. Don't create files a feature doesn't need.

| Tier | Use when | Files in `PLAN/<feature>/` |
|---|---|---|
| **S** (small) | Bug fix, copy change, one-layer tweak, about a day of work or less | No folder. A dated `PLAN/YYYY-MM-DD-<slug>.md` if a plan is needed at all |
| **M** (standard) | New screen or flow, or a PRD module touching 2+ layers | `PRD.md` · `IMPLEMENTATION_PLAN.md` · `ACCEPTANCE_CRITERIA.md` · `AI_HANDOFF.md` |
| **L** (large) | Also adds a service or plugin, background work, or cross-module wiring | M + `ARCHITECTURE.md` |
| **+ data** | Any table, column or model change, or an external API contract | add `DATA_MODEL.md` (any tier) |

## What each document is for

Each document answers one question. If you're tempted to write the same thing in two of them, it belongs in only one.

| Document | Answers | Contains | Changes |
|---|---|---|---|
| [PRD.md](_templates/PRD.md) | Why, and what? | PRD IDs in scope, user stories, scope and out-of-scope, constraints, `ASSUMPTION:` lines, open questions | Rarely, once Approved |
| [ACCEPTANCE_CRITERIA.md](_templates/ACCEPTANCE_CRITERIA.md) | When is it done? | PRD criteria quoted verbatim (the only copied text), flows, edge cases, error handling, a11y checks, Definition of Done | When scope changes, or rows get ticked |
| [IMPLEMENTATION_PLAN.md](_templates/IMPLEMENTATION_PLAN.md) | How, and in what order? | Phases in layer order with files, task checkboxes, dependencies, tests, status | Every session (checkboxes and status) |
| [ARCHITECTURE.md](_templates/ARCHITECTURE.md) | How do the parts fit? *(L only)* | Component table, sequence diagram, DI wiring, routes, platform integration | When the design changes |
| [DATA_MODEL.md](_templates/DATA_MODEL.md) | What gets stored? *(+data only)* | Fields, ER diagram, migration step, API contract, no-dose check | When the schema changes |
| [AI_HANDOFF.md](_templates/AI_HANDOFF.md) | Where are we, and what's next? | Status, next action, decisions log, blockers, files touched, validation commands | End of every session |

---

## Feature index

Status values: **Planned** (no folder yet) · **Draft** (plan written, not approved) · **Approved** · **In Progress** · **Built, check pending** (code and tests exist, `alalay-acceptance-check` not yet run) · **Done** (acceptance check passed and phone-verified) · **Deferred**.

| Feature (PRD name) | Code name | PRD IDs | Phase | Status | Plan |
|---|---|---|---|---|---|
| Setup and app skeleton | `setup` | SU-01–SU-08, CC-06 | 1 | Built, check pending | none, built before this system |
| Setup PIN step + text sizes (S) | `setup` | SU-02, SE-01, NF-07 | — | **Built, check pending** | [2026-12-06 note](2026-12-06-setup-phone-and-text-sizes.md) |
| Three text sizes, 0.85 / 1.0 / 1.4 (S) | `setup`, `profile` | SU-02, SE-01, NF-07 | — | **Built, check pending** | [2026-12-07 note](2026-12-07-three-text-sizes.md) |
| Setup split: short Setup + Home setup cards (M + data) | `setup`, `setup_task` | SU-01–SU-08, HO-01, HO-02 | — | **Built, check pending** (in-app run and phone check open) | [setup-split/](setup-split/AI_HANDOFF.md) |
| Filipino speech recognition & voice input fix (S) | `setup`, `speech` | SU-08, CH-01 | — | **Built, check pending** (phone check open) | [2026-12-11 note](2026-12-11-filipino-speech-fix.md) |
| Screen reader (header speaker icon) fix (S) | `screen_reader` | HO-01, HO-02, MA-01, SE-01, NF-06, NF-07, NF-13, NF-14 | — | **Built, check pending** (phone check open) | [2026-12-12 note](2026-12-12-screen-reader-fix.md) |
| Home | `home` | HO-01, HO-02 | — | Built, check pending | none |
| Basahin (offline reading) | `basahin` | BA-01–BA-05, BA-07–BA-10 | 2 | Built, check pending | none |
| Basahin: OCR enhancement | `basahin-ocr-enhancement` | BA-03–BA-05, BA-07–BA-10 | — | **Built, check pending** | [basahin-ocr-enhancement/](basahin-ocr-enhancement/PRD.md) |
| Basahin: info recognition & Paalala | `basahin-info-paalala` | BA-07, BA-08, CC-03 | — | **Built, check pending** | [basahin-info-paalala/](basahin-info-paalala/PRD.md) |
| Basahin: ask about the document | `basahin` | BA-06 | 3 | **Built, check pending** (AI layer implemented with offline fallback) | [lai/](lai/AI_HANDOFF.md) |
| Mga Alaala | `library` | MA-01, MA-02 | 2 | Built, check pending | none |
| Settings | `profile` | SE-01, SE-02 | — | Built, check pending | none |
| Alalay Chatbot (Tandaan / Itanong) | `lai` | CH-01–CH-12, CC-03–CC-05 | 3 | **Built, check pending** (Gemini REST + offline answers, saved chat; phone check with a real key open) | [lai/](lai/AI_HANDOFF.md) |
| Lai floating message + talk from the navbar (M) | `lai-bubble` | CC-01–CC-03, CH-01, CH-02, CH-11 | — | **Built, check pending** (phone check open) | [lai-bubble/](lai-bubble/AI_HANDOFF.md) |
| Lai session history (M + data) | `lai-sessions` | CH (extension; FR-1–FR-7, ASSUMPTION) | — | **Built, check pending** | [lai-sessions/](lai-sessions/AI_HANDOFF.md) |
| Lai photo (+ camera / upload) (M) | `lai-photo` | BA-02, BA-03, BA-06, BA-09–BA-11, CC-01, CC-03, CH-10, NF-09 | — | **Built, check pending** | [lai-photo/](lai-photo/AI_HANDOFF.md) |
| Offline Lai (on-device AI for everyday questions) | `offline-lai` | CH-10 (extended), CH-11, CH-12, CC-05 | 3 | **In Progress** (code done; 2026-12-06 phone check on a 3.7 GB Galaxy A12: no model gives usable Filipino, so no model is configured; next: decide on a 6 GB+ test phone) | [offline-lai/](offline-lai/AI_HANDOFF.md) |
| Lai offline command engine (navigation, settings, wake word, follow-ups) (L + data) | `lai-offline-commands` | CH-01, CH-02, CH-06, CH-10, CH-12, HO-01, SE-01, SU-03, SU-08, CC-01, CC-02, CC-06, CC-07, NF-01, NF-06–NF-09, NF-13, NF-14 | 5 | **In Progress** | [lai-offline-commands/](lai-offline-commands/AI_HANDOFF.md) |
| UI redesign v2 (match the Light design refs) | `ui-redesign` | presentation only (see handoff) | — | **Built, check pending** (setup bodies, dark theme and phone check open) | [ui-redesign/](ui-redesign/AI_HANDOFF.md) |
| Brand logo + dark theme (match Light and Dark refs) | `brand-dark` | SE-01, NF-05 (theme mode is an ASSUMPTION) | — | **Built, check pending** (fidelity pass for remaining screens open) | [brand-dark/](brand-dark/AI_HANDOFF.md) |
| **Paalala** (reminders) | `paalala` | PA-01–PA-09 | 4 | **Built, check pending** (phases 1–6) | [paalala/](paalala/AI_HANDOFF.md) |
| Sanayin (recall practice) | `sanayin` | SA-01–SA-09 | 4 | **Built, check pending** (phases 1–7) | [sanayin/](sanayin/PRD.md) |
| Sanayin: scaffolded hints | `sanayin-hints` | SA-06, SA-07 | — | **Built, check pending** | [sanayin-hints/](sanayin-hints/PRD.md) |
| iOS support (iPhone + iPad) (L) | `ios-support` | NF-12 (extended), SU-07, SU-08, PA-01–PA-03, BA-03, CH-01, NF-07, NF-09 | — | **Built, check pending** (iOS CI build passes; simulator start and iPhone check open) | [ios-support/](ios-support/AI_HANDOFF.md) |
| Custom human voice (recordings + on-phone voice model) (L) | `custom-voice` | CC-01, CC-02, CC-06, CC-07, SU-03, SU-06, SE-01, PA-02, PA-03, SA-01, NF-01, NF-12 | — | **In Progress** (playback built, no recordings yet; waiting for the adviser and the voice consent) | [custom-voice/](custom-voice/PRD.md) |
| Offline, accessibility, integration | — | CC-07, NF-01–NF-08 | 5 | Planned | none |
| Researcher screen | `researcher` | RE-01–RE-03 | 5 | Planned | none |
| Pamilya (family messaging) | `pamilya` | none | — | Deferred: **open question** | none |
| Scam check | `scam-shield` | BA-11 | — | **Built, check pending** | [scam-shield/](scam-shield/PRD.md) |
| Pakinggan caption mode | `pakinggan` | CH-13 | — | **Built, check pending** | [pakinggan/](pakinggan/AI_HANDOFF.md) |
| Security hardening & audit | `security-audit` | CC-06, NF-09, NF-10, SE-02 | — | **Built, check pending** (Phases 1–4 done; release keystore & phone check open) | [security-audit/](security-audit/SECURITY_AUDIT.md) |
| Environments: DEV / STAGING / PROD (L) | `environments` | NF-09–NF-12 (FR-1–FR-10) | — | **Draft** (PRD waits for approval; Phase 1 data-safety fixes built, phone check open) | [environments/](environments/AI_HANDOFF.md) |
| Senior-friendly wheel time picker (S) | `time_picker` | SU-04, SU-05, SE-01, NF-05–NF-07, NF-13, NF-14 | — | **Built, check pending** | [2026-12-10 note](2026-12-10-time-picker.md) |

**Open question on Pamilya:** the code has a Pamilya tab and `family_link` / `family_messages` tables, but PRD §12 lists "sharing data with family members" as a non-goal. Nobody should plan it until the group decides whether it stays.

---

## Workflow

Agents follow these steps in order for every M or L feature. Tier S work follows steps 1, 6, 7 and 9 only.

1. **Discovery.** Read the PRD rows for the feature, CLAUDE.md, and the code it touches (models, repositories, controllers, `app.dart`, routes). Grep callers of anything you'll change. Note what already exists: much of the model layer is built ahead of its screens.
2. **Planning.** Pick the tier. Create `PLAN/<feature>/` by copying the needed files from `_templates/`. Fill in PRD.md and ACCEPTANCE_CRITERIA.md first. Add an index row above, or update the existing one, to **Draft**.
3. **Requirements review.** Show the user PRD.md and ACCEPTANCE_CRITERIA.md. Unconfirmed items stay marked `ASSUMPTION:` or listed as open questions. **No feature code is written until the user approves**, then both files go to **Approved**.
4. **Architecture.** For tier L, write ARCHITECTURE.md (and DATA_MODEL.md if data changes) and check them against the `alalay-mvc` skill and `test/architecture/mvc_imports_test.dart`.
5. **Breakdown.** Write IMPLEMENTATION_PLAN.md: phases in layer order (model → repository → service → controller → view → wiring), each small enough for one session, each listing its files and tests.
6. **Implementation.** Work one phase at a time. Load the `alalay-mvc` skill for any Dart, `alalay-safety-and-voice` for any spoken text, plus feature skills (e.g. `flutter-android-reminders`). Write tests with the logic (`tdd` where it fits). Don't touch files outside the phase's list without noting why in AI_HANDOFF.md.
7. **Validation.** Run after every phase: `dart format lib/ test/`, `flutter analyze` (must say *No issues found*), `flutter test`. Tick a task only when its test passes.
8. **Documentation updates.** Before ending any session: tick checkboxes and set phase status in IMPLEMENTATION_PLAN.md, update AI_HANDOFF.md (progress, next action, decisions, files touched), and update the index row status.
9. **Completion review.** Run the `alalay-acceptance-check` skill. Fill in the evidence column in ACCEPTANCE_CRITERIA.md. **Stop and let the user verify on a phone**, and never start the next feature or phase until they say "continue". After they confirm, set the index row to **Done**.

## Agent rules

- Analyze the existing code before proposing changes. Reuse what's there.
- Never start M/L feature code without an Approved PRD and acceptance criteria.
- Follow CLAUDE.md and the existing MVC layering. No refactoring unrelated to the feature.
- Small, independently verifiable steps. Never mark a task done without a passing test or a stated manual check.
- Keep docs in sync with code in the same session the code changes.
- Write assumptions as `ASSUMPTION:` and keep them unconfirmed until the user confirms them. Never invent requirements: if the PRD doesn't say it, it's an assumption or an open question.
- Cite PRD IDs. Don't copy information between documents; link instead.
- Record blockers, open questions and dependencies in AI_HANDOFF.md as soon as they appear.
- Don't create documents the tier doesn't require.
- Status claims must be honest: "Built, check pending" until the acceptance check has run.

## Conventions

- **Folder names:** kebab-case, using the module's code name (`paalala`, `sanayin`, `lai`, `researcher`). The index maps code names to PRD names.
- **File names:** `UPPER_SNAKE.md` as in `_templates/`. One-off plans: `YYYY-MM-DD-<slug>.md` at the PLAN root.
- **Header block:** every doc starts with a small table (Status, Last updated, plus doc-specific rows).
- **Dates:** ISO `YYYY-MM-DD`.
- **Requirement refs:** always the PRD ID. New feature-specific requirements are `FR-1`, `FR-2` … within that feature's PRD.md.
- **Code refs:** relative links from the doc. From `PLAN/<feature>/` that is e.g. `[reminder.dart](../../lib/models/reminder.dart)`.
- **Task numbers:** `<phase>.<task>` (e.g. `2.3`), so AI_HANDOFF.md can point at them.
