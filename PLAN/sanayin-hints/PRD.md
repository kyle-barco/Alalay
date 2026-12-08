# Scaffolded Hints on Misses: PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | M |
| **PRD IDs** | SA-06, SA-07, CC-01, CC-02 |
| **Sprint / phase** | Extension to Sanayin (Phase 4) |
| **Code name** | `sanayin-hints` (inside `sanayin`) |
| **Last updated** | 2026-12-07 |

## Overview
Scaffolded Hints on Misses extends **Sanayin** (`/sanayin`, `SanayinController`, `SanayinScreen`) so that when a senior gives an incorrect answer, Alalay offers a gentle clue (category or first-letter cue) and lets them try again before revealing the full answer.

## Problem
Currently in `SanayinController._record()`, a wrong answer immediately reveals `_savedAnswer` via `ReplyTemplates.practiceWrong(_savedAnswer)` and advances to the next question. Seniors miss the chance to recall the answer with a small nudge.

## Goals
- Offer a gentle hint (category clue or first-letter cue) on a miss before revealing the answer.
- Allow the senior to try answering again after receiving the hint.
- Preserve the existing answer-reveal flow (`ReplyTemplates.practiceWrong(_savedAnswer)`) and Leitner logging (`SA-05`, `SA-09`) when the senior still misses or asks to reveal the answer.

## Users
- **Senior (primary):** Practices recall in Sanayin and gets a supportive hint on a miss.

## User stories
- As a senior, when I miss a recall question, I want Alalay to give me a gentle clue (its category or first letter) and let me try again, so that I can recall it myself before being told the answer.

## Functional requirements
| ID | Summary | Priority |
|---|---|---|
| FR-1 | `ASSUMPTION:` On the first incorrect answer for a question, `SanayinController` sets a hint state (category clue or first-letter cue) and speaks a short Filipino hint (`ReplyTemplates`) instead of immediately revealing `_savedAnswer`. | Should |
| FR-2 | `ASSUMPTION:` After receiving the hint, the senior can submit another answer or tap/say "Ipakita ang sagot" (or "Hindi ko po maalala") to reveal the answer via the existing `_record(PracticeResult.wrong)` flow. | Should |
| FR-3 | `ASSUMPTION:` If the senior's second attempt is still wrong, `_record(PracticeResult.wrong)` runs as usual and reveals `_savedAnswer`. | Should |

## Non-functional requirements
- **CC-01 / CC-02:** Spoken hint uses "po", ≤ 3 sentences, shows as caption, and triggers vibration.
- **NF-06 / NF-07 / NF-14:** ≥ 64 dp touch targets, no overflow at 2.2× text scale, strict MVC.

## Scope
**In:**
- Hint generation (category clue from `PracticeSource` or first-letter cue from `_savedAnswer`) in `SanayinController`.
- Spoken hint + caption in `ReplyTemplates` and UI hint banner + "Ipakita ang sagot" button in `SanayinScreen`.

**Out:**
- AI-generated hints (SA-03: no AI in Sanayin).
- Scoring changes, penalties, or Leitner box rule changes (SA-05, SA-07).

## Dependencies and constraints
- Reuses `SanayinController` ([sanayin_controller.dart](../../lib/controllers/sanayin_controller.dart)), `PracticeItem` ([practice_item.dart](../../lib/models/practice_item.dart)), `ReplyTemplates`, and `StringsFil`.

## Assumptions
- `ASSUMPTION:` **Hint limit:** One scaffolded hint is offered per question before revealing the answer on a second miss.
- `ASSUMPTION:` **Hint selection:** First-letter cue is used when `_savedAnswer` has a non-empty first letter; category clue (`PracticeSource`) is available as a fallback or companion cue.

## Open questions
1. **Owner: User/Adviser** — Should the hint show both category and first-letter cue together, or alternate/prefer one over the other?
2. **Owner: User/Adviser** — Should "Hindi ko po maalala" bypass the hint and reveal the answer immediately, or also offer the hint first?
