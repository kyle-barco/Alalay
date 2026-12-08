# Lai floating message and talk-from-anywhere: PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | M |
| **PRD IDs** | CC-01, CC-02, CC-03, CH-01, CH-02, CH-11, NF-06, NF-07 |
| **Sprint / phase** | — (UI rework of phase 3 chatbot + captions) |
| **Code name** | `lai-bubble` (`AssistantBubbleController`, `LaiBubbleOverlay`, `ListeningCard`) |
| **Last updated** | 2026-12-08 |

## Overview
What Lai says outside the chat page appears in one floating card above the navbar, or at the bottom of an opened screen. It grows out of the centre Lai button and shrinks back into it when done. The senior can also talk to Lai from any tab by tapping that Lai button, which opens a small centred listening card instead of a full-screen view.

## Problem
- Each screen draws Lai's caption inline (`CaptionView`) in its own spot. The caption pushes content down and "pops up anywhere".
- Each caption carries two pills, "Ulitin" and "Mas mabagal", that take space on small phones.
- Talking to Lai means leaving the current tab for the chat page.
- The listening view covers the whole screen, so the senior loses sight of where they were.

## Goals
- Every spoken output is still captioned and vibrated, now in one consistent place (CC-01).
- Slower replay stays one tap away (CC-02).
- Push-to-talk works from every tab (CH-01). What was heard is shown before acting (CH-02).
- Saves still need "Oo" (CC-03). Urgent words still show the call buttons within 1 second, on any screen (CH-11).

## Users
The senior.

## User stories
- As a senior on the Library tab, I see what Lai said just above the navbar, so I don't have to look for it (CC-01).
- As a senior, I tap the message to hear it slower, tap again to stop it, and tap after it ends to hear it again (CC-02).
- As a senior, I drag the message down to close it, or drag it up to open the full chat.
- As a senior on Home, I tap the Lai button and just talk, without leaving Home (CH-01, CH-02).
- As a senior, when I ask Lai to remember something from Home, I answer Oo or Hindi on the floating message before anything is saved (CC-03).
- As a senior, if I say "Masakit ang dibdib ko" on any tab, the call-family and 911 buttons appear at once (CH-11).

## Functional requirements

| ID | Summary | Priority |
|---|---|---|
| CC-01 | Captions for every spoken output, shown in the floating message | Must |
| CC-02 | Slower replay through tapping the message | Must |
| CC-03 | Oo / Hindi in the floating message before any save, edit or delete | Must |
| CH-01 | One tap on the navbar Lai button starts listening on any tab | Must |
| CH-02 | "Narinig ko po: …" shown live in the listening card | Must |
| CH-11 | Urgent sheet opens on whatever screen is showing | Must |
| FR-1 | The floating message never appears on the Lai chat page, in first-run Setup, on the Basahin camera, or on the full-screen alarm (those keep their inline caption) | ASSUMPTION (user-confirmed 2026-12-08) |
| FR-2 | The message hides about 4 s after Lai stops speaking; a drag down hides it at once and stops speech | ASSUMPTION |
| FR-3 | Tap action and hint: speaking → "I-tap para bumagal"; speaking slowly → "I-tap para huminto"; done → "I-tap para ulitin". A matching icon (gauge, stop, refresh) sits in the top-right corner | ASSUMPTION |
| FR-4 | A drag up on the Lai button, the message or the listening card opens the Lai chat page | ASSUMPTION (user request 2026-12-08) |
| FR-5 | Enter and exit animation grows from, and shrinks into, the bottom centre (the Lai button); only a fade with reduced motion | ASSUMPTION |
| FR-6 | Listening is a centred card over a dim scrim, with Tapos and Kanselahin; tapping the scrim cancels | ASSUMPTION (user request 2026-12-08) |

## Non-functional requirements
- NF-06: Tapos, Kanselahin, Oo and Hindi are at least 64 dp tall. The whole message is the tap target.
- NF-07: the message and the listening card scroll inside at 2.2× text and never clip.

## Scope
**In:**
- the floating message on the 4 tabs and on opened screens
- tap-to-slower / stop / repeat
- drag down to close, drag up to open the chat
- talking from the navbar Lai button
- the small listening card, also used on the Lai page
- moving the urgent and "open screen" listeners to the app level

**Out:**
- session history (separate feature: `PLAN/lai-sessions/`)
- talking from opened screens that have no navbar
- changing the chat page's own message bubbles
- the dark alarm caption's pills

## Dependencies and constraints
- Lock scope: Home, Lai and reminders are never locked; the overlay sits above the lock gate's content but never over the PIN pad.
- No doses anywhere.
- The app never dials by itself.
- All text comes from `StringsFil` / `ReplyTemplates`; all sizes from `AlalayTheme`.

## Technical considerations
- `SpokenReplyMixin` ([spoken_reply_mixin.dart](../../lib/controllers/spoken_reply_mixin.dart)) already holds the caption and speaking state, and `repeatCaption`, `repeatSlower` and `stopSpeaking`. A new `captionSerial` lets one controller follow all of them.
- `ShellController` already knows the tab. A `NavigatorObserver` on `AppRoutes.navigatorKey` tells which route is on top.
- `LaiController` already has `listen`, `stopListening`, `cancelListening`, `heard`, `pendingQuestion`, `confirm`, `cancel` and `urgent`.
- `StackedAnswers` and `UrgentAlertSheet` are reused.

## Assumptions
- ASSUMPTION: the tappable message, labelled "Mas mabagal" for screen readers while that is its action, meets CC-02's "Mas mabagal button". **Confirm or reject at approval.**
- ASSUMPTION: about 4 s hold after speech ends is long enough to read a three-sentence reply. The full text stays in the Lai chat.
- ASSUMPTION: on opened screens the message sits about 88 dp above the bottom, so it clears one pinned button row (MicBar, Oo/Hindi).

## Open questions
1. CC-02 wording, see the first assumption. (User.) It blocks the panel acceptance row, not the build.
