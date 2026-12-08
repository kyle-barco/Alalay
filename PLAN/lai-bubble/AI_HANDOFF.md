# Lai floating message and talk-from-anywhere: AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending |
| **Current phase** | All 5 phases built; phone check open |
| **Last session** | 2026-12-08 |

## Context
Lai's spoken captions move from per-screen inline cards to one floating message above the navbar (or the bottom of opened screens). Tapping the navbar Lai button talks to Lai from any tab, through a small centred listening card. See [PRD.md](PRD.md) and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md). The session history request is a separate feature (`PLAN/lai-sessions/`, not started).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`, `flutter-animations`
- [spoken_reply_mixin.dart](../../lib/controllers/spoken_reply_mixin.dart), [caption_view.dart](../../lib/views/widgets/caption_view.dart), [main_shell.dart](../../lib/views/screens/shell/main_shell.dart), [lai_screen.dart](../../lib/views/screens/lai/lai_screen.dart)

## Progress
- **Done:** Phases 1–5. Tests: `assistant_bubble_controller_test` (7), `lai_bubble_overlay_test` (6, incl. the pull), `listening_card_test` (3); Lai screen tests now open the chat with a long press. Full suite 614 passing, analyze clean.
- **In progress:** none.
- **Remaining:** phone check of the 📱 rows in ACCEPTANCE_CRITERIA.md, then `alalay-acceptance-check`.

## Next recommended action
Phone check: on Home, tap the Lai button (small listening card), save something (Oo / Hindi in the bubble), drag the Lai button up (chat opens); on Library, watch a message grow from the Lai button and shrink back.

## Decisions
- 2026-12-08: the floating message covers the 4 tabs and opened screens. First-run Setup, the Basahin camera hint and the full-screen alarm keep their inline caption (user choice).
- 2026-12-08: the hint text and corner icon follow the tap action: bumagal → huminto → ulitin (user delegated the wording).
- 2026-12-08: a drag down dismisses; a drag up on the Lai button, the message or the listening card opens the chat (user request).
- 2026-12-08: "execute" taken as approval of PRD and acceptance criteria. CC-02 goes with the tappable card (screen-reader hint "Mas mabagal"); still open for the user to confirm.
- 2026-12-08: the Lai button rules live in `AssistantBubbleController` (needs both Shell and Lai), not `ShellController`.
- 2026-12-08: a long press on the Lai button also opens the chat, because drags are hard for some seniors and for screen-reader users.
- 2026-12-08: Sanayin and SetupTask keep their inline caption (new tap style): their caption is the practice question or the task instruction and must stay on the page.
- 2026-12-08: the bubble hides while a sheet or dialog is open (it covered the urgent sheet's 911 button and Basahin's reminder "Oo" in tests).
- 2026-12-08: pulling the Lai button up is interactive (user request): the navbar follows the finger to the top with the Lai page rising under it like a drawer; past `AlalayTheme.pullOpenAt` (35%) or a flick it opens, otherwise it slides back. The navbar fades back in at the bottom after opening. Drag-ups on the bubble and the listening card still open the chat directly.
- 2026-12-08: tap action moved into `SpokenReplyMixin` (`CaptionAction`, `captionAction`, `tapCaption`) so inline cards and the bubble share one rule.

## Blockers and open questions
- CC-02 wording: does the tappable card count as the "Mas mabagal button"? (user)

## Known issues
- On opened screens the bubble sits 88 dp above the bottom and can cover content for a few seconds; a drag down closes it. Watch for this in the phone check.
- `check_replies.py` reports 3 older failures (`confirmMedicine`, `nextReminder`), present before this feature.

## Files touched
- `PLAN/lai-bubble/*`, `PLAN/README.md`, `CLAUDE.md`
- New: `lib/controllers/assistant_bubble_controller.dart`, `lib/views/widgets/lai_bubble_overlay.dart`, `lib/views/widgets/listening_card.dart`
- Edited: `spoken_reply_mixin.dart`, `caption_view.dart`, `main_shell.dart`, `lai_screen.dart`, `app.dart`, `app_routes.dart` (`TopRouteObserver`), `app_config.dart`, `theme.dart`, `strings_fil.dart`; `captionInline` in Basahin, Paalala, Sanayin, SetupTask controllers; inline captions removed from Library, Profile, Settings, Pamilya, Paalala list, Basahin text view
- Tests: three new files above, `lai_screen_test.dart`

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```

## 2026-12-08: pull-to-open reworked (user request)
- Only the round Lai button drags (key `lai-fab`); the navbar stays put. While pulled it shows `AlalayGlyph.arrowUp` (new glyph) and the Lai page hangs under it, travelling from the button's bottom edge to the top of the screen (`_measureTravel` in `main_shell.dart`).
- On the Lai tab the button shows the mic and tapping it listens (`AssistantBubbleController.laiButtonTapped` no longer skips the Lai tab).
- The mic button beside Send in the Lai type box is removed.
- Needs a phone check of the drag feel.
- The Lai page's speaking row (MicBar + type button) is removed; the chat input is always shown (no autofocus). The navbar's centre mic is the only mic on the chat page.
- 2026-12-08: while pulled, the Lai button's centre sits on the chat page's top edge, which shows a thin line in the header wave colour (`headerEdge`). After a tab switch a bobbing up-arrow over the button hints the pull for 2 s, at most once per 10 s (`ShellController.laiHint`, `AppConfig.laiHintShow/Cooldown`). The floating message keeps a faint yellow border after speaking (`AlalayTheme.floatEdgeAlpha`); no fill tint.
- Pull visuals: the tab behind dims up to `AlalayTheme.pullDim` (50% black) as the chat page rises; soft shadows on the page edge and the lifted Lai button; the pull hint is a bold yellow chevron on a small dark disc.
