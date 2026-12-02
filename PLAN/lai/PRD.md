# Alalay Chatbot (Lai): PRD

| | |
|---|---|
| **Status** | Approved (2026-11-27, offline layer built) |
| **Tier** | L |
| **PRD IDs** | CH-01–CH-12, CC-03, CC-04, CC-05 (BA-06 is a later step; see Scope) |
| **Sprint / phase** | 3 |
| **Code name** | `lai` (`LaiController`, `/lai`) |
| **Last updated** | 2026-12-02 (online/offline chat addendum) |

## Overview
The senior taps one button on the Lai screen, speaks, and Lai saves, recalls, reminds or answers in short Filipino replies with "po". The offline rules path comes first and covers the core phrases; Gemini sits on top of it later. "Magsalita" on Home opens it (HO-01).

## Problem
Seniors forget where they put things, whether they took their medicine and what they were told. Typing is hard for them, and a wrong or invented answer is worse than none.

## Goals
- Voice save and recall that works in airplane mode (CH-12, CC-07).
- Nothing is saved, edited or deleted without a repeat-back and "Oo" (CC-03).
- Never invent an answer (CC-04), never give medical advice (CC-05), and show urgent buttons at once (CH-11).

## Users
The senior (primary). The researcher reads `ai_interactions` logs later (RE-xx, out of scope here).

## User stories
- As a senior, I say "Tandaan mo, nasa mesa ang salamin ko" and hear it repeated back before it is saved. (CH-03, CC-03)
- As a senior, I ask "Nasaan ang salamin ko?" and get the latest record with its time. (CH-04, CH-05)
- As a senior, I say "Nakainom na ako" and the pending medicine reminder closes. (CH-09)
- As a senior, I say "Masakit ang dibdib ko" and see "Tawagan ang pamilya" and "911" at once. (CH-11)

## Functional requirements
| PRD ID | Summary | Priority |
|---|---|---|
| CH-01, CH-02 | Push-to-talk; "Narinig ko po: ..." shown before acting | Must |
| CH-03, CC-03 | Save by category after repeat-back | Must |
| CH-04, CH-05, CC-04 | Recall with time and synonyms; "Wala pa po akong naitalang tungkol diyan" when nothing matches | Must |
| CH-07 | Set reminder by voice after confirming date and time | Must |
| CH-08 | Edit and delete by voice after confirming | Must |
| CH-09 | Medicine log closes the pending reminder | Must |
| CH-11 | Urgent words show call and 911 buttons within 1 second; never auto-dial | Must |
| CH-12 | Core phrases work offline | Must |
| CC-05 | Kind refusal and referral for dose, diagnosis and medicine-advice questions, online and offline | Must |
| CH-06, CH-10 | Follow-ups and everyday questions (online only) | Should |

## Scope
**In:** the offline rules path, `LaiController`, the Lai screen, wiring, and tests. Then the Gemini layer once Firebase is configured.
**Out:** Pakinggan caption mode (CH-13), the Pamilya tab, doses anywhere, and BA-06 until the AI layer exists. Doses are never stored.

## Dependencies and constraints
- Online path uses the Gemini REST API with a developer key passed at build time (`--dart-define-from-file=secrets.json`, gitignored). No key means offline rules only. Firebase is no longer used.
- Lai is never PIN-locked (CLAUDE.md privacy rule 4).
- Mask names as `[PANGALAN]` before any AI call. No audio is stored.
- `CALL_PHONE` is not held, so urgent calls open the dialer through `CallService` only.

## Technical considerations
Reuse: [parsed_intent.dart](../../lib/models/parsed_intent.dart), [offline_intent_parser.dart](../../lib/services/nlp/offline_intent_parser.dart), [safety_rules.dart](../../lib/services/nlp/safety_rules.dart), the stub [lai_screen.dart](../../lib/views/screens/lai/lai_screen.dart), and the `ai_interactions` table (schema v3). The pending-confirm flow in the Library controller is the pattern to follow.

## Assumptions
- ASSUMPTION: `ParsedIntent` documents "Level 2a" saves (saved at once, undone with "Mali"). That conflicts with CC-03 for new saves. This plan follows CC-03 for every save, so repeat-back and "Oo" come first. The "auto-save off" setting is not honoured.
- ASSUMPTION: Offline path first, Gemini second, as in the approved plan.

## Open questions
1. Confirm the CC-03 versus "Level 2a" decision above. Owner: user. It blocks the controller's confirm flow.
2. ~~Who configures the Firebase project and App Check?~~ Resolved 2026-12-02: Gemini REST with an API key instead (user decision). Firebase AI Logic + App Check stays the hardening path before a public release.

## Addendum 2026-12-02: online/offline chat
Approved by the user with the plan on 2026-12-02 (decisions: REST + API key, chat saved in the encrypted DB, offline answers from rules + local data, a text box).

**In:** Gemini over REST; the chat history saved in `chat_messages` (newest 100, cleared by "Burahin lahat" and "Bagong usapan" after Oo); a "Nag-iisip po" bubble; one message at a time; "Subukan ulit" on replies Lai could not give; an "Offline na sagot" tag on rule answers given while Gemini was wanted but unreachable; an Online/Offline header status; typed messages; name masking before every Gemini call (Lai and Basahin); clock, date, today's and next reminder, help, greeting and thanks answered from the phone online or offline.

- ASSUMPTION: Saving the chat is allowed by CC-06 and NF-09 because it stays in the encrypted database on the phone and has doses blanked out. The old in-memory-only choice is replaced.
- ASSUMPTION: CH-10's offline wording ("the app says internet is needed") is kept for general questions; the reply now also offers "Subukan ulit", which asks Gemini again once online.
