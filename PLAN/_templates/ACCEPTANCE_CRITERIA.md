# <Feature name>: acceptance criteria

| | |
|---|---|
| **Status** | Draft <!-- Draft · Approved --> |
| **Last updated** | YYYY-MM-DD |

<!-- This file says DONE WHEN. The PRD criteria are quoted verbatim, because the
     panel tests their exact wording. That is the only place PRD text is copied.
     Everything else here is feature-specific detail the PRD leaves open. -->

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| XX-01 | Must | | | ☐ |

<!-- Status: ☐ open · ☑ met · 📱 needs phone check · ⏸ deferred -->

## User flows
<!-- Numbered happy paths, one per main flow: trigger → what the senior sees/hears → result. -->

## Edge cases
- [ ] <!-- e.g. app killed mid-flow, permission revoked, time already past, empty data -->

## Error handling
- [ ] <!-- what the senior hears and sees when each failure happens; no silent failures -->

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget

## Tests required
- [ ] <!-- unit: models/rules · repository: SQL · controller: with fakes from test/helpers/fakes.dart · widget: screen -->

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone
- [ ] PLAN/README.md index row set to **Done**
