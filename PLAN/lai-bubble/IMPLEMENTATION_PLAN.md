# Lai floating message and talk-from-anywhere: implementation plan

| | |
|---|---|
| **Status** | In Progress (all phases built; phone check open) |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 1 starts |
| **Last updated** | 2026-12-08 |

> **Deviations, 2026-12-08** (see AI_HANDOFF.md, Decisions): Phase 2 lives in `AssistantBubbleController` (`laiButtonTapped`, `openChat`), not `ShellController`, since it needs both the shell and Lai. Sanayin and SetupTask keep their inline card (new tap style), because their caption is the question or instruction. The bubble also hides while a sheet or dialog is open.

## Phase overview

| # | Phase | Status | Depends on | PRD IDs |
|---|---|---|---|---|
| 1 | Mixin state + bubble controller | Completed | none | CC-01, CC-02 |
| 2 | Shell Lai-button rules | Completed | 1 | CH-01 |
| 3 | Card restyle + overlay host + animation | Completed | 1 | CC-01, CC-02, NF-07 |
| 4 | Listening card, confirm and urgent in the overlay | Completed | 2, 3 | CH-01, CH-02, CC-03, CH-11 |
| 5 | Remove inline captions + test updates | Completed | 3 | CC-01 |

---

## Phase 1: mixin state + bubble controller

**Objective:** one controller knows which spoken message to float, its tap action and when to hide it.

**Files:**
- `lib/controllers/spoken_reply_mixin.dart` (edit)
- `lib/controllers/assistant_bubble_controller.dart` (new)
- `lib/config/app_config.dart` (edit: `bubbleHold`)
- `lib/app.dart` (edit: provider)
- `test/controllers/assistant_bubble_controller_test.dart` (new)

**Tasks:**
- [x] 1.1 Mixin: `captionSerial`, `spokeSlower`, `captionInline` (default false).
- [x] 1.2 `AssistantBubbleController`:
  - sources, which are Lai, Library, Paalala, Sanayin, Profile, Basahin, SetupTask, Pakinggan, and Home if it speaks
  - `ShellController`
  - `setRoute`
  - `visible`, `suppressed`, `current`
  - `action` (`BubbleAction`), `tap()`, `dismiss()`
  - the hold timer
- [x] 1.3 `captionInline` overrides: Basahin while the camera is open, Paalala while the full-screen alarm shows.
- [x] 1.4 Wire the provider in `app.dart`, after its sources.

**Tests / validation:**
- [x] Bubble controller: shows on a new say, hides after hold, suppressed on the Lai tab and `/setup`, slower → stop → repeat, dismiss stops speech, ignores inline sources.
- [x] `flutter analyze` clean · `flutter test` green

**Outcome:** bubble state is testable without any UI.

---

## Phase 2: shell Lai-button rules

**Files:** `lib/controllers/shell_controller.dart`, `test/controllers/shell_controller_test.dart`

**Tasks:**
- [x] 2.1 `laiButtonPressed()`: on the Lai tab it does nothing; otherwise it returns `talk`, so the view calls `LaiController.listen()`.
- [x] 2.2 `laiButtonDraggedUp()` selects the Lai tab.

**Tests / validation:**
- [x] Unit tests for both.

---

## Phase 3: card restyle + overlay host + animation

**Files:**
- `lib/views/widgets/caption_view.dart` (edit)
- `lib/views/widgets/lai_bubble_overlay.dart` (new)
- `lib/routes/app_routes.dart` (edit: observer)
- `lib/app.dart` (edit: builder stack)
- `lib/config/theme.dart` (edit: `bubbleBottomClear`, bubble max height)
- `lib/utils/strings_fil.dart` (edit)
- `lib/views/screens/shell/main_shell.dart` (edit: tap and drag on the Lai button)
- `test/views/lai_bubble_overlay_test.dart` (new)

**Tasks:**
- [x] 3.1 `CaptionView`:
  - the pills are replaced by a whole-card tap
  - hint line and corner icon, taking `action` and `onTap`
  - `onDark` keeps its pills
- [x] 3.2 Overlay host:
  - positioned above the navbar on the shell, and above `bubbleBottomClear` elsewhere
  - scale and fade from bottom centre, a fade only with reduced motion
  - drag down to dismiss, drag up to open the chat
  - max height with scrolling inside
- [x] 3.3 Strings: `bubbleTapSlower`, `bubbleTapStop`, `bubbleTapRepeat`, `bubbleDragHint`.
- [x] 3.4 Setup's inline card uses the new style, with the action read from `SetupController`.

**Tests / validation:**
- [x] Library message above the navbar, drag down removes it, no Ulitin pill, 2.2× with no overflow.

---

## Phase 4: listening card, confirm and urgent in the overlay

**Files:**
- `lib/views/widgets/listening_card.dart` (new)
- `lib/views/widgets/lai_bubble_overlay.dart` (edit)
- `lib/views/screens/lai/lai_screen.dart` (edit: remove `_Listening`, move the urgent and open-screen listeners)
- `test/views/listening_card_test.dart` (new)
- `test/views/lai_screen_test.dart` (edit)

**Tasks:**
- [x] 4.1 `ListeningCard`:
  - scrim, centred card, pulsing mic
  - "Nakikinig...", the heard text
  - Tapos and Kanselahin; tapping the scrim cancels; dragging up opens the chat
- [x] 4.2 Oo / Hindi (`StackedAnswers`) in the bubble while `pendingQuestion != null`; dismissing calls `cancel()`.
- [x] 4.3 The urgent sheet and open-screen requests are handled by the overlay host through `AppRoutes.navigatorKey`.

**Tests / validation:**
- [x] Talk from Home, save confirm from Home, urgent from Home, listening card behaviour.

---

## Phase 5: remove inline captions + test updates

**Files:**
- `CaptionView` call sites on Library, Profile, Settings, Pamilya, Sanayin, the Paalala list, the Basahin text view and SetupTask
- their tests

**Tasks:**
- [x] 5.1 Remove the inline captions (keep Setup, the Basahin camera hint and the Paalala alarm).
- [x] 5.2 Update the tests that tap Ulitin / Mas mabagal on those screens, so they tap the bubble instead.
- [x] 5.3 `graphify update .`, then run the full validation.

**Outcome:** the acceptance criteria are ready for `alalay-acceptance-check` and the phone check.
