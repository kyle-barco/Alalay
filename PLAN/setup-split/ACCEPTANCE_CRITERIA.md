# Setup split: acceptance criteria

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-06 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| SU-01 | Must | Filipino or English can be selected; Filipino is the default | `setup_controller_test` language choice | ☑ |
| SU-02 | Must | The senior picks the smallest line they can read; captions everywhere use that size | `setup_screen_test` reading check; `setup_controller_test` reading check | ☑ |
| SU-03 | Must | The chosen values are saved and used by every spoken reply | `setup_controller_test` listening presets | ☑ |
| SU-04 | Must | A helper enters names and times; there is no dose field anywhere in the app | `setup_task_controller_test` medicines group; `setup_task_screen_test` "adding a medicine from the card" (Home → repeat-back → Oo → Tapos na → next reminder + alarm scheduled) and "Wala akong gamot" | ☑ |
| SU-05 | Must | Both are saved; the family number powers the urgent-call button | `setup_task_controller_test` family + practice | ☑ |
| SU-06 | Must | Setup cannot finish until consent is accepted; consent date and form version are stored | `setup_screen_test` Simulan disabled until consent; `setup_controller_test` finish | ☑ |
| SU-07 | Must | Camera, microphone, notifications, exact alarms, full-screen alerts and battery exemption are each requested with a Filipino explanation; a denied permission shows how to fix it | `setup_controller_test` permissions; `setup_screen_test` permissions right after Magpatuloy | ☑ |
| SU-08 | Should | Setup reports whether a Filipino TTS voice and the offline Filipino speech pack are installed | `setup_controller_test` voice and speech pack check | ☑ |
| HO-01 | Must | "Ano ito?" opens Basahin and "Magsalita" opens the chatbot, each reachable in one tap | `home_screen_test` main actions above the fold with the card | ☑ |
| HO-02 | Must | Home shows the next reminder and whether today's practice is done | `home_screen_test` today at a glance | ☑ |

## User flows
1. **Fresh install:** Welcome/language → Magpatuloy → **1 Permissions** → 2 Text size → 3 Voice → 4 Downloads → 5 Consent (Sang-ayon) → Done → Home. The header reads "Hakbang n sa 5".
2. **First card:** Home shows "Ihanda ang Alalay · 1 sa 4 — Idagdag ang gamot mo". Simulan opens `/setup-task` (medicines). The helper adds a medicine and Alalay repeats it back. After Oo → Tapos, Home shows the next card (family) with "2 sa 4", and the reminder card shows the new medicine.
3. **Mamaya na:** on the medicines card, Mamaya na shows the family card. After the app restarts, the medicines card shows again.
4. **"None" answers:** "Wala akong gamot", "Wala po" on family, a picked practice time, and "Ako lang po" on the lock card each mark their task done and advance the card.
5. **All done:** the card is gone, and Home looks as it does today.

## Edge cases
- [x] Upgrade from v7 with `setup_done = 1`: no card shown (FR-7).
- [x] Upgrade from v7 with `setup_done = 0`: the short Setup runs, then all 4 cards.
- [x] Back pressed inside a task before Tapos: nothing is marked done, and medicines still waiting for Oo are dropped.
- [x] "Mamaya na" on every remaining task hides the card until the app opens again (changed from "cycles back": a lone last task would otherwise never go away). `setup_task_controller_test` "Mamaya na moves on for this session only".
- [x] "Burahin lahat" resets `setup_tasks_done`.
- [ ] No local model URL: Downloads shows only the voice check.

## Error handling
- [x] A repository or lock failure while saving a task: Alalay speaks a `ReplyTemplates` error line, the task stays undone, and nothing throws into the UI.
- [x] Invalid family phone: Tapos stays disabled, as in Setup today.
- [x] Dose typed in a medicine name: rejected with the existing spoken reason.

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07), for Setup steps, the Home card and `/setup-task`
- [x] At 2.2×, the two main Home actions are visible without scrolling, with the setup card showing (`home_screen_test` "at 2.2x text both main actions fit above the fold…"). Fixed 2026-12-07: when the titles or hint words do not fit half-width tiles, the two actions become full-width rows (disc left, words right, `AlalayTheme.homeCardWidePadding`), so no word breaks ("Magsal-ita") and both stay above the fold.
- [ ] `Semantics` on every interactive widget

## Tests required
- [x] `app_settings_test`: `setupTasksDone` round-trips through `toMap`/`fromMap`; `copyWith`
- [x] Schema migration v7→v8: `setup_done=1` gives all tasks done, `setup_done=0` gives none
- [x] `setup_controller_test`: new step order; consent gate; stepCount 5
- [x] `setup_task_controller_test`: each "none" path; medicine dose rejection and repeat-back; PIN save/clear; `later()` rotation; persistence; save failure keeps the task undone
- [x] `setup_screen_test`: walk all steps at max text with no overflow
- [x] `setup_task_screen_test`: each task at 360×740 and 2.2×
- [x] `home_screen_test`: card "1 sa 4"; card hidden when all done; main actions above the fold at max text

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone
- [ ] PLAN/README.md index row set to **Done**
