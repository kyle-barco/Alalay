# Sanayin: acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-11-26, user said "now implement it"; assumptions adopted) |
| **Last updated** | 2026-11-26 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| SA-01 | Must | At the practice time the app asks "Magsanay po tayo sandali?"; "Mamaya na lang" postpones it | sanayin_controller_test (invite, later, daily alarm); alarm firing: Needs phone check | 📱 |

| SA-02 | Must | Each session asks at most three due items, lowest box first | sanayin_controller_test "at most three items"; repositories_test dueItems | ☑ |

| SA-03 | Must | Every question comes from a fixed template filled with a saved memory; no AI is used and it works offline | practice_question_builder_test (templates only, no AI, no network) | ☑ |

| SA-04 | Must | Personal info follows the full schedule; upcoming dates until the date passes; conversation notes for 7 days; item locations use only the latest location and retire after 3 days or a new save; home checks and medicine logs are never practiced | practice_question_builder_test (every rule); repositories_test sync | ☑ |

| SA-05 | Must | A correct answer moves the item up one box (1, 2, 4, 7, 14 days); a wrong answer or "Hindi ko po maalala" returns it to Box 1 | sanayin_controller_test correct/miss/forgot; practice_item_test | ☑ |

| SA-06 | Must | Answers are normalized and fuzzy-matched against key words, so small mishearings still count | sanayin_controller_test "small mishearing" | ☑ |

| SA-07 | Must | Correct: "Tama po! Magaling." Wrong: "Ayos lang po. Ang itinala ninyo: ..." No scores are shown | sanayin_controller_test; sanayin_screen_test (no score text) | ☑ |

| SA-08 | Must | A missed item is asked once more at the end of the same session | sanayin_controller_test "asked once more" | ☑ |

| SA-09 | Must | Every answer is logged with date, box and result | schema_migration_test (box column); repositories_test recordAnswer | ☑ |


Status: ☐ open · ☑ met · 📱 needs phone check · ⏸ deferred

## User flows
1. **Daily invitation:** practice time arrives (app closed) → notification/alert → tap opens `/sanayin` → hears and sees "Magsanay po tayo sandali?" → "Oo" starts, "Mamaya na lang" postpones.
2. **Session:** question 1 spoken and captioned → senior answers by voice or typing → kind feedback → next, up to 3 → missed items are asked once more → closing line.
3. **Don't remember:** "Hindi ko po maalala" → item to Box 1 → "Ayos lang po. Ang itinala ninyo: …" → retest at end.
4. **Nothing due:** opening `/sanayin` with no due items says so kindly and offers to go back.

## Edge cases
- [ ] App killed mid-session: answered items are already logged; unanswered items stay due.
- [ ] Opened twice in one day after finishing: only newly due items are asked, never more than 3 per session.
- [ ] Source memory edited or deleted mid-session: item is retired and skipped.
- [ ] Event date passes: item retires (SA-04).
- [ ] Item location: a newer save for the same item retires the old one; older than 3 days retires.
- [ ] Home check and medicine log memories never produce items.
- [x] Blank typed answers are ignored; nothing heard by the mic asks "Pakiulit po?" and is never scored (changed from the first draft: a mic failure must not count as forgetting).
- [ ] Two missed items: retest each once, in order.
- [ ] Time zone or clock change: alarm is rescheduled on resume.

## Error handling
- [ ] Speech recognition unavailable: typed answer path is offered with a Filipino explanation.
- [ ] Exact alarms or notifications denied: Setup's permission guidance is shown; a fallback notification is used.
- [ ] Database failure during log write: spoken template, session ends safely, no crash.

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget
- [ ] No score, streak or percentage is shown anywhere (SA-07)
- [ ] No dose text, no network call, no audio file (CC-05, CC-06)

## Tests required
- [ ] Model: `PracticeLog` with `box`; Leitner transitions incl. Box 5 stays 5
- [ ] Question builder: one test per SA-04 rule row
- [ ] Repository: schema v3 → v4 migration; `addLog` stores box; sync inserts once and retires expired
- [ ] Controller (fakes + `FixedClock`): max 3, lowest box first, correct/wrong/forgot/postpone, retest once, one log row per answer, errors never throw to UI
- [ ] Widget: Sanayin screen at 360×740 and 2.2× text
- [ ] `flutter test test/architecture/`

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone (daily alarm with app closed, airplane mode session)
- [ ] PLAN/README.md index row set to **Done**
