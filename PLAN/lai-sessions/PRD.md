# Lai session history: PRD

| | |
|---|---|
| **Status** | Approved (2026-12-08) |
| **Tier** | M + DATA_MODEL (schema v8 → v9 → v10) |
| **PRD IDs** | None directly. Extends CH (chat); touches CC-01, CC-03, NF-07, NF-09. New requirements below are FR-n and marked ASSUMPTION. |
| **Sprint / phase** | Unassigned (user request, 2026-12-08) |
| **Code name** | `lai-sessions` (`ChatSession`, `ChatHistoryController`, `/lai-history`) |
| **Last updated** | 2026-12-09 |

## Overview
Lai's chat is split into **sessions**, like the chat list in Claude. A hamburger icon at the top right of the Lai page opens a **history screen**. It has a "Bagong usapan" button and two lists:
- **Usapan**: past chats with Lai.
- **Abiso**: what Lai said around the rest of the app (the floating messages).

An old Lai chat can be opened and continued, and any session can be deleted after Oo / Hindi.

## Change 2026-12-09 (user, after the phone try)
- **One history.** Usapan and Abiso are no longer two lists. What Lai says on other screens joins the **current Lai chat** as a notice bubble with a small "Abiso" tag, under the same session and 30-minute rule. Schema v10 adds `chat_messages.notice` and turns the old Abiso sessions into normal chats (see [DATA_MODEL.md](DATA_MODEL.md)).
- **History is a side panel** like Claude's: it opens from the ☰ with one circle reveal, has a small "+ Bagong usapan" row, a "Kamakailan" list, and a ⋯ menu with "Burahin" on each row.
- Approved in the 2026-12-09 plan ("Lai page redesign").

## Change 2026-12-09, second round (user, from screenshots)
- The panel's ⋯ menu offers **I-pin / Alisin sa pin, Palitan ang pangalan, I-archive / Ibalik, Burahin** (styled like the app: card colour, 64 dp rows, Burahin in red after a divider). Schema v11 adds `chat_sessions.pinned` and `archived`. Pinned chats sit under "Naka-pin" and are never pruned; archived chats fold into "Naka-archive (n)" at the bottom and are not resumed on start. Renaming uses a small dialog with I-save / Kanselahin; only Burahin asks Oo / Hindi.
- The panel header matches the Lai page: a dark band with Lai's avatar, "Lai" and "Mga usapan", and the ✕ exactly where the ☰ was. Dividers separate the header, "+ Bagong usapan" and the lists.
- "Subukan ulit" is gone from the Lai chat; the newest bubble's tap still repeats.
- The Lai button casts a stronger shadow while it is dragged.

## Problem
Today there is one endless chat, capped at the newest 100 messages. "Bagong usapan" (the refresh icon) **deletes** it, so the senior loses what was said. The things Lai said on other screens (Library, Paalala, Basahin and the rest) float for a few seconds and are gone, with no way to read them again.

## Goals
- The senior can go back to an earlier conversation without losing it when starting a new one.
- The senior, or a family member helping, can re-read what Lai said around the app.
- Lai's online answers use only the current conversation as context, so an old topic does not leak into a new one.

## Users
- **The senior:** starts new chats, reads old ones.
- **A family member helping:** reads back what Lai told the senior.

## User stories
- As a senior, I tap "Bagong usapan" and get an empty chat, and my old chat is still in the history. (FR-1)
- As a senior, I come back after a while and Lai starts fresh, without me pressing anything. (FR-2)
- As a senior, I open yesterday's chat and keep talking in it. (FR-4)
- As a family member, I open "Abiso" and read what Lai told my parent about their medicine reminder this morning. (FR-5)
- As a senior, I delete a chat I don't want kept, after Lai asks me to confirm. (FR-6, CC-03)

## Functional requirements

| ID | Summary | Priority |
|---|---|---|
| FR-1 | "Bagong usapan" starts a new Lai session. It no longer deletes anything, so it needs no Oo / Hindi. | Must (ASSUMPTION) |
| FR-2 | A new session also starts by itself when the last message is more than 30 minutes old (`AppConfig.sessionIdle`), for app notices too. | Must (user, 2026-12-07) |
| FR-3 | The phone keeps the newest 30 sessions (`AppConfig.sessionKeep`) and up to 100 messages in each. Older ones are removed quietly. | Must (user, 2026-12-07) |
| FR-4 | A Lai session's title is the first thing the senior said in it, shortened. Opening it from the history continues it: new messages go into it, and Gemini gets its last turns as context. | Must (ASSUMPTION) |
| FR-5 | Every floating message Lai shows outside the Lai page joins the current Lai chat as an "Abiso" notice (changed 2026-12-09; was a separate read-only list). | Must (user, 2026-12-07) |
| FR-6 | Each session can be deleted from the history after Oo / Hindi (CC-03). | Should (ASSUMPTION) |
| FR-7 | The refresh icon at the top right of the Lai page becomes a hamburger icon that opens the history screen. | Must (user, 2026-12-07) |

## Non-functional requirements
- **NF-09:** sessions stay only in the encrypted database on the phone. Doses are blanked as today. "Burahin lahat" erases them.
- **NF-07:** the history screen works at 2.2× text on 360×740.
- **Lock scope:** the history belongs to Lai, which must never be locked.

## Scope
**In:** sessions for Lai and for app messages; the history screen; continuing a Lai session; deleting a session; the v9 migration that keeps today's chat as one session.

**Out:**
- Search in the history.
- Renaming sessions.
- Exporting or sharing sessions.
- Family app or server sync (Sprint 2, needs a server).
- Recording what the *senior* said outside Lai: nothing is heard there.

## Dependencies and constraints
- lai-bubble (committed `8ba327b`): `AssistantBubbleController` is the one place that knows which floating message is shown.
- No new packages. Doses are never stored (`LaiMessage.safe`, `validate()`).
- The screen uses only existing widgets: `ListCard`, `ListRow`, `PillSegments` and `PinnedConfirm`.

## Technical considerations
- Reuse `chat_messages` for both kinds, adding a `session_id` column. A new `chat_sessions` table holds the kind, title and times. See [DATA_MODEL.md](DATA_MODEL.md).
- [`ChatRepository`](../../lib/repositories/chat_repository.dart) gains the session queries. [`LaiController`](../../lib/controllers/lai_controller.dart) keeps a current session id, and `_history()` already reads only `_messages`, so loading one session at a time limits Gemini's context.
- A new `ChatHistoryController` holds the list, the Lai / Abiso switch, opening and deleting. That keeps it out of `LaiController`, which is already large.

## Decisions (user, 2026-12-08)
- The history is a **full screen** (`/lai-history`).
- After 30 minutes idle, opening the Lai page shows an **empty new chat**. The old one is in the history.
- The two lists are **"Usapan"** (Lai chats) and **"Abiso"** (what Lai said on other screens). The user left the name to us and asked for something professional.

## Assumptions
- ASSUMPTION: the same floating message shown again (tap to repeat) is not logged twice.
- ASSUMPTION: deleting the session that is open now leaves an empty new chat.

## Open questions
None.
