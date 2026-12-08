# Lai session history: acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-12-08) |
| **Last updated** | 2026-12-08 |

## PRD requirements
No PRD ID covers sessions. The feature rows are FR-1–FR-7 from [PRD.md](PRD.md), and they become binding when this file is Approved. The PRD rows this feature must not break:

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| CC-03 | Must | Before any save, edit or delete, the app repeats back what it understood and waits for "Oo" or "Hindi" | Controller test: delete session asks first; Hindi keeps it | ☐ |
| NF-07 | Must | No clipped or overflowing text on any screen | History screen widget test at 2.2× on 360×740 | ☐ |
| NF-09 | Must | Only on the phone, in an encrypted SQLite database; no audio stored | Repository test: erase clears sessions; dose blanked in title | ☐ |

| FR | Done when | Evidence | Status |
|---|---|---|---|
| FR-1 | "Bagong usapan" empties the Lai chat without a question, and the old chat is listed in the history | Controller + widget test | ☐ |
| FR-2 | A message more than 30 min after the last starts a new session (FixedClock); one within 30 min joins the current one | Controller test | ☐ |
| FR-3 | A 31st session removes the oldest; a session keeps its newest 100 messages | Repository test | ☐ |
| FR-4 | Opening an old Lai session shows its messages; the next message joins it, and Gemini gets only its turns | Controller test with FakeAiService | ☐ |
| FR-5 | A floating message shown on Library appears in the current Lai chat with an Abiso tag; a tap-to-repeat does not add it again; Lai replies on the Lai page never appear there | Bubble controller test | ☐ |
| FR-6 | Delete asks Oo / Hindi; Oo removes the session and its messages; Hindi keeps them | Controller test | ☐ |
| FR-7 | The Lai page header shows a hamburger icon (with a semantics label) that opens `/lai-history` | Widget test | ☐ |

## User flows
1. **New chat:** on the Lai page, tap ☰, then "Bagong usapan". The empty Lai page shows Lai's greeting status. The old chat is first in the Usapan list.
2. **Continue:** tap ☰, then a row under Usapan. The Lai page shows that chat at the bottom. Speak, and the reply joins it.
3. **App messages:** after Library says something, open the Lai page. The message is in the chat with a small "Abiso" tag.
4. **Delete:** tap ☰, then the delete icon on a row. "Burahin ko po ba ang usapang ito?" appears with Oo / Hindi. Oo removes the row and says that it was deleted.
5. **Idle:** chat, wait 31 minutes, then open the Lai page. It is empty, and the earlier chat is in the history.

## Edge cases
- [ ] Upgrade from v8 with a chat: the chat is one Lai session, titled from its first user message.
- [ ] Upgrade from v8 with no chat: no sessions, and the history shows the empty state.
- [ ] Deleting the open session leaves an empty new chat.
- [ ] A question waiting for Oo (save confirm) when the session rolls over: the pending question stays answerable, and its messages stay in the session they started in.
- [ ] A session with only Lai messages (no user text) gets a date title, not an empty one.
- [ ] "Burahin lahat" clears both lists, and the controllers forget the open session.
- [ ] A dose said in the first message is blanked in the title.

## Error handling
- [ ] If the database fails while loading the history, the screen shows "Hindi ko po mabuksan ang mga lumang usapan." (`ReplyTemplates`) and the Lai page keeps working in memory.
- [ ] If a delete fails, Lai says so, and the row stays.
- [ ] A failed assistant log is only logged (`AppLogger`); the floating message still shows.

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget (hamburger, rows, delete, segments)

## Tests required
- [ ] Model: `ChatSession` validate (kind, title length, dose, last ≥ started), map round trip
- [ ] Migration: v8 → v9 with and without messages; v9 → v10 marks old Abiso messages as notices
- [ ] Repository: start, insert with session, prune overall and per session, delete, sessions order, erase
- [ ] Controller: `LaiController` rollover, continue, new session; `ChatHistoryController` list, switch, delete confirm; bubble logging
- [ ] Widget: Lai header ☰ opens history; panel at 2.2×; ⋯ → Burahin asks first
- [ ] `flutter test test/architecture/`

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone
- [ ] PLAN/README.md index row set to **Done**
