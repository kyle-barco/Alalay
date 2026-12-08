# Scaffolded Hints on Misses: acceptance criteria

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-07 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| SA-06 | Must | Answers are normalized and fuzzy-matched against key words, so small mishearings still count | | ☐ |
| SA-07 | Must | Correct: "Tama po! Magaling." Wrong: "Ayos lang po. Ang itinala ninyo: ..." No scores are shown | | ☐ |
| CC-01 | Must | Every spoken output also shows as a caption at the calibrated size and triggers a vibration pattern | | ☐ |
| CC-02 | Must | Every reply uses "po" and has at most three sentences; a "Mas mabagal" button replays it slower | | ☐ |

## User flows
1. **Incorrect answer → Hint → Retry → Correct:**
   - Senior submits an incorrect answer → `SanayinController` offers a gentle hint (category or first-letter cue) without revealing `_savedAnswer` → Senior tries again and answers correctly → `ReplyTemplates.practiceCorrect` is spoken and logged.
2. **Incorrect answer → Hint → Reveal answer:**
   - Senior submits an incorrect answer → Hint is shown/spoken → Senior taps "Ipakita ang sagot" or misses again → `_record(PracticeResult.wrong)` reveals `_savedAnswer` via `ReplyTemplates.practiceWrong(_savedAnswer)`.
3. **Correct answer on first try:**
   - Senior answers correctly → No hint is shown; `ReplyTemplates.practiceCorrect` is spoken immediately.

## Edge cases
- [ ] Empty or punctuation-only `_savedAnswer` — falls back to category clue without crashing.
- [ ] Unexpected error during hint display — handled by `_fail()` without leaving the UI stuck.

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget

## Tests required
- [ ] Controller tests: first miss triggers hint, retry correct succeeds, second miss / reveal shows `_savedAnswer`, first-try correct skips hint.
- [ ] Widget tests: hint card renders in `SanayinScreen` with ≥ 64 dp "Ipakita ang sagot" button.
- [ ] Architecture test (`test/architecture/mvc_imports_test.dart`) passes.

## Definition of Done
- [ ] All rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` · `flutter test` all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] `IMPLEMENTATION_PLAN.md`, `AI_HANDOFF.md`, and `PLAN/README.md` updated
- [ ] `alalay-acceptance-check` skill run; user confirmed on a real phone
