# Lai floating message and talk-from-anywhere: acceptance criteria

| | |
|---|---|
| **Status** | Approved (rows built and tested; 📱 = needs your phone check) |
| **Last updated** | 2026-12-08 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| CC-01 | Must | Every spoken output also shows as a caption at the calibrated size and triggers a vibration pattern | `assistant_bubble_controller_test` new reply floats then hides; `lai_bubble_overlay_test` Library message above navbar (1.0×, 2.2×) | 📱 |
| CC-02 | Must | Every reply uses "po" and has at most three sentences; a "Mas mabagal" button replays it slower | `assistant_bubble_controller_test` tap goes slower → stop → repeat; card's screen-reader hint is "Mas mabagal" (see PRD assumption) | 📱 |
| CC-03 | Must | No row is written to memories or reminders, edited or deleted until the senior answers "Oo" to a repeat-back | `assistant_bubble_controller_test` drag down saves nothing; `lai_bubble_overlay_test` save from Home asks Oo / Hindi, Oo saves | 📱 |
| CH-01 | Must | One tap starts listening; listening stops after a short silence | `assistant_bubble_controller_test` Lai button talks in place; `lai_bubble_overlay_test` Lai button on Home | 📱 |
| CH-02 | Must | "Narinig ko po: ..." appears before the app acts, so the senior can correct it | `listening_card_test` shows what was heard | 📱 |
| CH-11 | Must | "Masakit ang dibdib ko" or "Nahihilo ako" shows large "Tawagan ang pamilya" and "911" buttons within 1 second, online or offline; the app never dials by itself | `lai_bubble_overlay_test` urgent words on Home open the call sheet; bubble steps aside | 📱 |

## User flows
1. **Message on a tab:**
   1. On Library, Lai speaks.
   2. The card grows from the Lai button and settles above the navbar.
   3. It shows the text, "Binabasa nang malakas", the hint "I-tap para bumagal" and a gauge icon.
   4. Speech ends, the hint becomes "I-tap para ulitin", and about 4 s later the card shrinks back into the Lai button.
2. **Tap cycle:** while speaking, a tap replays slower (hint becomes "I-tap para huminto"). A tap stops it. After it stops, a tap repeats it.
3. **Dismiss / open chat:** a drag down closes the card at once and stops speech. A drag up opens the Lai chat page.
4. **Talk from Home:**
   1. Tap the Lai button.
   2. A small listening card appears in the centre and shows what was heard.
   3. Listening ends after silence or on Tapos.
   4. Lai's reply appears in the floating card. You stay on Home.
5. **Save from Home:** "Tandaan mo nasa mesa ang susi" shows the repeat-back with Oo / Hindi in the card. Oo saves it; Hindi or a drag down saves nothing.
6. **Urgent from Home:** "Masakit ang dibdib ko" opens the call-family / 911 sheet over Home.

## Edge cases
- [ ] Lai speaks while you're on the Lai tab: no floating message.
- [ ] Switching to the Lai tab while the card shows hides it.
- [ ] Two controllers speak back to back: the card shows the newest and the hold timer restarts.
- [ ] Basahin camera hint and the full-screen alarm keep their inline caption, with no duplicate card.
- [ ] First-run Setup: no floating message, and its inline card uses the new tap style.
- [ ] Microphone not allowed: the listening card isn't shown, and Lai's "how to fix it" reply shows in the card.
- [ ] App sent to the background while listening: listening is cancelled and the card closes.

## Error handling
- [ ] Speech recognition fails or hears nothing: the card closes and Lai's "Pakiulit po?" shows in the floating message.
- [ ] TTS fails: the caption still shows and the hold timer still hides it.

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget: the card is a live region with a button label for its action and the drag hint

## Tests required
- [ ] Controller: `test/controllers/assistant_bubble_controller_test.dart`
- [ ] Controller: `ShellController` Lai-button tap and drag-up tests
- [ ] Widget: `test/views/lai_bubble_overlay_test.dart`. Library message, drag down, no Ulitin pill, save confirm, urgent. Run at 360×740 and 2.2×.
- [ ] Widget: `test/views/listening_card_test.dart`. Heard text, Tapos, Kanselahin, scrim cancels, not full screen.
- [ ] Update the existing screen tests that expect inline `Ulitin` / `Mas mabagal` or the full-screen listening view.
- [ ] `flutter test test/architecture/`

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone
- [ ] PLAN/README.md index row set to **Done**
