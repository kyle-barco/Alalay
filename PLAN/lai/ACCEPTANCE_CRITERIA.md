# Alalay Chatbot (Lai): acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-11-27, offline layer built) |
| **Last updated** | 2026-12-02 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| CC-03 | Must | No row is written to memories or reminders, edited or deleted until the senior answers "Oo" to a repeat-back | `lai_controller_test.dart` | ☑ |
| CC-04 | Must | If no record or text matches, the reply is "Wala pa po akong naitalang tungkol diyan"; no invented answer appears in any test | `lai_controller_test.dart` | ☑ |
| CC-05 | Must | Dose, diagnosis and medicine-recommendation questions get a kind refusal and a referral, both online and offline, in 100% of guarded test phrases | `lai_controller_test.dart`, `ai_json_validator_test.dart` | ☑ |
| CH-01 | Must | One tap starts listening; listening stops after a short silence | `lai_controller_test.dart` | ☑ |
| CH-02 | Must | "Narinig ko po: ..." appears before the app acts, so the senior can correct it | `lai_controller_test.dart` | ☑ |
| CH-03 | Must | Item location, home check, medicine log, conversation note and personal info are each saved under the right category after a repeat-back | `lai_controller_test.dart` | ☑ |
| CH-04 | Must | "Nasaan ang salamin ko?" returns the latest matching record with its time; records older than 3 days add "Medyo matagal na po ito" | `lai_controller_test.dart` | ☑ |
| CH-05 | Must | salamin, antipara and eyeglasses find the same record | `lai_controller_test.dart` | ☑ |
| CH-06 | Should | "Eh yung susi?" works after a recall question (online) | `lai_controller_test.dart` (`resolves contextual follow-up via AI service`) | ☑ |
| CH-07 | Must | "Paalalahanan mo ako bukas ng alas tres" creates a reminder after confirming the date and time | `lai_controller_test.dart` | ☑ |
| CH-08 | Must | "Mali, nasa mesa pala" and "Burahin mo yung tungkol sa susi" change or remove the record after confirming | `lai_controller_test.dart` | ☑ |
| CH-09 | Must | "Nakainom na ako" saves a medicine log and closes the pending medicine reminder | `lai_controller_test.dart` | ☑ |
| CH-10 | Should | Online, simple questions get a short answer with "po"; offline the app says internet is needed | `lai_controller_test.dart` (`answers everyday question online with po`, `offline fallback`) | ☑ |
| CH-11 | Must | "Masakit ang dibdib ko" or "Nahihilo ako" shows large "Tawagan ang pamilya" and "911" buttons within 1 second, online or offline; the app never dials by itself | `lai_controller_test.dart` | ☑ |
| CH-12 | Must | "Tandaan mo ...", "nasa ...", "Nasaan ...?", "Nakainom na ba ...?", "naka-lock" and "napatay" work in airplane mode | `lai_controller_test.dart` | ☑ |

CH-06 and CH-10 AI layer implemented with offline rules fallback.

## Addendum 2026-12-02 checks (not PRD rows; see PRD addendum)

| Check | Evidence | Status |
|---|---|---|
| Gemini REST request: key in header only, roles, schema; 4xx/5xx/blocked throw | `gemini_client_test.dart` | ☑ |
| Timeout, daily cap, bad JSON and unsafe replies (no "po", dose) return null; replies cut to 3 sentences | `gemini_service_test.dart` | ☑ |
| Clock, date, reminders, help, greeting and thanks answered without Gemini, online or offline | `lai_controller_test.dart`, `name_mask_and_local_questions_test.dart` | ☑ |
| Offline general question: "Subukan ulit"; after reconnecting, retry gets a Gemini answer with the earlier (offline) turns as context, no duplicate user bubble | `lai_controller_test.dart` | ☑ |
| Rule answers while Gemini is unreachable carry the "Offline na sagot" tag; Gemini answers do not | `lai_controller_test.dart`, `lai_screen_test.dart` | ☑ |
| One message at a time (second send ignored while busy) | `lai_controller_test.dart` | ☑ |
| Chat survives a restart, newest 100 kept, cleared by Bagong usapan (after Oo) and Burahin lahat | `lai_controller_test.dart`, `chat_repository_test.dart` | ☑ |
| Doses never stored in the chat | `chat_repository_test.dart`, `lai_controller_test.dart` | ☑ |
| Names masked before Gemini, restored on the phone | `lai_controller_test.dart`, `name_mask_and_local_questions_test.dart` | ☑ |
| Typed message, thinking bubble, offline tag and retry at 360×740 and 2.2× text, no overflow | `lai_screen_test.dart` | ☑ |
| Online answer with a real key on a phone; airplane-mode switch and back | phone check | ☐ |

## User flows
1. **Save:** tap mic → says "Tandaan mo, nasa mesa ang salamin ko" → sees "Narinig ko po: ..." and a repeat-back with Oo/Hindi → "Oo" → saved and spoken → caption and vibration.
2. **Recall:** tap mic → "Nasaan ang antipara ko?" → latest record with its time, or the CC-04 reply.
3. **Urgent:** any urgent phrase → "Tawagan ang pamilya" and "911" buttons appear at once; the dialer opens only on tap.

## Edge cases
- [ ] Silence, or speech not understood: Lai asks the senior to say it again.
- [ ] Microphone permission denied: shows how to fix it (SU-07 wording).
- [ ] No family number saved: the urgent sheet shows 911 only, with a spoken note.
- [ ] "Hindi" at the repeat-back saves nothing.
- [ ] Controller disposed mid-await: no crash (`safeNotify`).

## Error handling
- [ ] Repository or service failures are caught and answered with a `ReplyTemplates` string, so no await throws into the UI.
- [ ] AI failure, timeout or daily cap falls back to the offline rules path.

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget

## Tests required
- [ ] Controller tests with fakes: save, recall, synonyms, reminder, edit, delete, medicine log, urgent, medical refusal, no-match
- [ ] A guarded-phrase table test for CC-05 and an urgent-phrase table test for CH-11
- [ ] Screen test at 360×740 and 2.2× text
- [ ] `flutter test test/architecture/`

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone
- [ ] PLAN/README.md index row set to **Done**
