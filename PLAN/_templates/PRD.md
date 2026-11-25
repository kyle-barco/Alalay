# <Feature name>: PRD

| | |
|---|---|
| **Status** | Draft <!-- Draft · Approved · In Progress · Done · Deferred --> |
| **Tier** | M <!-- M or L; see PLAN/README.md#document-tiers --> |
| **PRD IDs** | <!-- e.g. PA-01–PA-09, CC-01, CC-03. Source: .claude/skills/alalay-acceptance-check/references/prd-requirements.md --> |
| **Sprint / phase** | <!-- PRD §9 phase number --> |
| **Code name** | <!-- folder/route/controller name in lib/, if different from the PRD module name --> |
| **Last updated** | YYYY-MM-DD |

<!-- This file says WHY and WHAT. Cite PRD IDs; never restate their acceptance
     criteria here (they live in ACCEPTANCE_CRITERIA.md). Delete any section that
     has nothing feature-specific to say. -->

## Overview
<!-- 2–4 sentences: what the senior gets, and where it lives in the app (tab, route). -->

## Problem
<!-- What goes wrong for the senior today without this feature. -->

## Goals
<!-- Bullets. Each one traces to a PRD ID or a PRD §6 success metric. -->

## Users
<!-- Usually: the senior (primary), a helper during Setup, the researcher. Name only those who touch this feature. -->

## User stories
<!-- "As a senior, I …, so that …" (cite the PRD ID at the end of each story). -->

## Functional requirements
<!-- Table: PRD ID | one-line summary | Priority (Must/Should/Could).
     Add feature-specific requirements that the PRD leaves open as FR-1, FR-2 … and mark each ASSUMPTION until the user confirms it. -->

## Non-functional requirements
<!-- Only the NF-xx IDs that this feature puts at risk (e.g. NF-04 reminder accuracy). -->

## Scope
**In:**
**Out:** <!-- Include anything from PRD §12 non-goals that someone might drift into. -->

## Dependencies and constraints
<!-- Other features, packages already in pubspec.yaml, Android permissions, CLAUDE.md rules (lock scope, no doses, privacy). -->

## Technical considerations
<!-- Existing code to reuse (models, repositories, skills). Link files: [reminder.dart](../../lib/models/reminder.dart) -->

## Assumptions
<!-- "ASSUMPTION: …" lines. Each one stays here until the user confirms it, then becomes a requirement or a decision in AI_HANDOFF.md. -->

## Open questions
<!-- Numbered. Owner + what is blocked until it is answered. -->
