# Scam & Fraud Shield (BA-11): acceptance criteria

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-02 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| BA-11 | Could (needs assessment) | Messages asking for a PIN or OTP, with unknown links or prize claims are flagged before reading | | ☐ |
| CC-01 | Must | Every spoken output also shows as a caption at the calibrated size and triggers a vibration pattern | | ☐ |
| CC-02 | Must | Every reply uses "po" and has at most three sentences; a "Mas mabagal" button replays it slower | | ☐ |
| CC-06 | Must | No audio file is created; no photo leaves the phone; only the transcript or OCR text needed for the answer is sent to the AI | | ☐ |
| CC-07 | Must | With airplane mode on, reading aloud, core saving and recall phrases, reminders and practice all work | | ☐ |

## User flows
1. **Flagged message before reading (Camera or Gallery):**
   - Trigger: Senior captures a photo or picks a gallery screenshot in Basahin containing a PIN/OTP request, unknown link, or prize claim.
   - What the senior sees/hears: Before reading the document aloud, Basahin displays a clear warning banner/card, vibrates, and speaks a short Filipino warning with "po" explaining that the message may be a scam.
   - Result: The document is not read aloud automatically; the senior can choose to cancel/scan again or proceed if they wish (`ASSUMPTION`).
2. **Safe message (no scam indicators):**
   - Trigger: Senior scans a normal bill, letter, or medicine label.
   - What the senior sees/hears: No scam warning is shown; `BasahinController.showDocument` proceeds directly to `readAloud()` as before.

## Edge cases
- [ ] Message contains multiple indicators (e.g. prize claim + unknown link) — flagged once with a clear warning.
- [ ] Normal utility bill or medicine label with numbers/amounts (e.g. account number, ₱1,200.00) — must NOT false-positive as a PIN/OTP or prize claim.
- [ ] Empty or whitespace-only OCR text — not flagged as a scam.
- [ ] Works identically in airplane mode (offline).

## Error handling
- [ ] If TTS or vibration fails during warning, the visual warning card and caption remain visible on screen.

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget

## Tests required
- [ ] Unit tests for scam detection rules (PIN/OTP, unknown links, prize claims, and non-scam bills/medicine labels).
- [ ] Controller tests for `BasahinController` (flagged document pauses before `readAloud()`, safe document reads immediately, proceed/cancel actions).
- [ ] Widget tests for `BasahinScreen` scam warning UI (renders warning, buttons ≥ 64 dp, no overflow at 2.2×).
- [ ] Architecture test (`test/architecture/mvc_imports_test.dart`) passes.

## Definition of Done
- [ ] All applicable rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone
- [ ] PLAN/README.md index row set to **Done**
