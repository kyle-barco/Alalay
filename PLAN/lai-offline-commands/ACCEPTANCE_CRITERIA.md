# Lai Offline Command Engine: acceptance criteria

| | |
|---|---|
| **Status** | Approved |
| **Last updated** | 2026-12-11 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence (test name or "Needs phone check") | Status |
|---|---|---|---|---|
| CC-01 | Must | Every spoken output also shows as a caption at the calibrated size and triggers a vibration pattern | | ☐ |
| CC-02 | Must | Every reply uses "po" and has at most three sentences; a "Mas mabagal" button replays it slower | | ☐ |
| CC-06 | Must | No audio file is created; no photo leaves the phone; only the transcript or OCR text needed for the answer is sent to the AI | | ☐ |
| CC-07 | Must | With airplane mode on, reading aloud, core saving and recall phrases, reminders and practice all work | | ☐ |
| CH-01 | Must | One tap starts listening; listening stops after a short silence | | ☐ |
| CH-02 | Must | "Narinig ko po: ..." appears before the app acts, so the senior can correct it | | ☐ |
| CH-06 | Should | "Eh yung susi?" works after a recall question (online) | | ☐ |
| CH-12 | Must | "Tandaan mo ...", "nasa ...", "Nasaan ...?", "Nakainom na ba ...?", "naka-lock" and "napatay" work in airplane mode | | ☐ |
| HO-01 | Must | "Ano ito?" opens Basahin and "Magsalita" opens the chatbot, each reachable in one tap | | ☐ |
| SE-01 | Must | Text size, voice speed, pitch, vibration and practice time can be changed at any time | | ☐ |
| SU-03 | Must | The chosen values are saved and used by every spoken reply | | ☐ |
| SU-08 | Should | Setup reports whether a Filipino TTS voice and the offline Filipino speech pack are installed | | ☐ |
| NF-01 | Must | End of speech to start of spoken reply, using rules: 2 s or less | | ☐ |
| NF-06 | Must | Height of main action buttons: At least 64 dp | | ☐ |
| NF-07 | Must | Captions at the largest calibrated size: No clipped or overflowing text on any screen | | ☐ |
| NF-08 | Must | Core functions usable in airplane mode: All rows marked "Works" in the concept's online/offline table | | ☐ |
| NF-09 | Must | Only on the phone, in an encrypted SQLite database; no audio stored | | ☐ |
| NF-13 | Must | Filipino by default with "po"; English available | | ☐ |
| NF-14 | Must | Strict MVC; zero `flutter analyze` issues; unit tests for all parsing and scheduling rules | | ☐ |

## User flows

1. **Offline navigation (Filipino / English / Taglish):** With internet disabled, senior says or types "Punta tayo sa reminders" or "Buksan ang Settings" → engine matches `NAVIGATE_PAALALA` / `NAVIGATE_SETTINGS` with high confidence → app navigates to the real screen and Lai confirms in Filipino with "po" (caption + vibration + offline TTS).
2. **Offline theme switch:** Senior says "Paki-linawan ang screen" or "Padilimin ang screen" → `SET_LIGHT_MODE` / `SET_DARK_MODE` executes `SettingsController.setThemeMode(...)` → theme updates immediately, persists in SQLCipher, and survives app restart.
3. **Offline text size adjustment & follow-up:** Senior says "Pakilakihan ang text" → `INCREASE_TEXT_SIZE` increases `SettingsController.textScale` one step → senior says "Lakihan mo pa" → increases one more step → senior says "Isa pa" → increases another step (or says already at maximum if at upper bound) → senior says "Ibalik sa normal ang text" → resets to default (`1.0`).
4. **Offline TTS volume & speed:** Senior says "Lakasan mo ang boses mo" / "Hinaan mo ang boses mo" / "Bagalan mo ang pagsasalita" / "Bilisan mo nang kaunti" / "Ibalik sa normal ang bilis" → `SettingsController` updates `volume` / `speechRate`, applies immediately to `TtsService`, persists in SQLCipher, and Lai speaks the confirmation at the new setting.
5. **Back navigation follow-up:** Senior says "Pumunta sa Paalala" → app opens Paalala → senior says "Balik tayo" → app navigates back to the previous screen.
6. **Question / negation / ambiguity safety:**
   - "Ano ang ibig sabihin ng Light Mode?" → does NOT change theme; treats as question/conversation.
   - "Huwag mong lakihan ang text." → does NOT increase text size; acknowledges without changing settings.
   - "Hindi ko makita nang maayos." → medium confidence / ambiguous; asks whether the senior wants larger text or Light Mode without executing either.
7. **Offline wake word (single and combined utterance):** With wake-word monitoring enabled in Settings and internet disabled, senior says "Lai" → listening UI activates → senior says command → executes locally. Or senior says "Lai, pumunta ka sa Paalala" → wake word stripped → navigates to Paalala directly.
8. **Online AI with local-first priority (Phase 5):** With online AI enabled, "Buksan ang Paalala" or "Padilimin ang screen" executes locally without calling Gemini; general conversation ("Ano ang magandang ulam ngayon?") still uses Gemini when online and falls back gracefully offline.

## Edge cases

- [ ] At minimum or maximum text size, volume, or speech speed: Lai politely informs the senior that it is already at the limit without throwing or corrupting settings.
- [ ] Already on the requested screen (e.g., "Pumunta sa Home" while on Home): Lai politely confirms without duplicating routes.
- [ ] "Balik tayo" when there is no previous screen / already at root: Lai politely responds without popping the root route.
- [ ] Stale or unrelated context: after "Pakilakihan ang text", if the senior says "Nasaan ang salamin ko?", the old text-size context does not interfere; a subsequent unrelated "Isa pa" after context reset asks for clarification.
- [ ] STT misrecognitions / phonetic variants (e.g., "pakilakihan ang teks", "pumunta sa palala", "padilimen ang iskrin", "bagalan mo pagsalita"): normalized via `TextMatcher` and matched accurately.
- [ ] Typed vs. spoken parity: identical transcript sent via `LaiController.send()` and `LaiController.listen()` executes the exact same command and action.
- [ ] Existing offline phrases preserved: `SafetyRules` (urgent/medical), `LocalQuestions` (time/date/reminders), memory save/recall/edit/delete, and medicine logs continue to work identically.
- [ ] TTS-to-wake-word feedback loop: Lai's own spoken reply ("Binubuksan na po...") never re-triggers the wake-word detector.
- [ ] App lifecycle: wake-word monitoring stops cleanly when the app is backgrounded/paused and never opens duplicate microphone sessions.
- [ ] Schema v11 → v12 upgrade: existing settings row is preserved when adding `wake_word_enabled`.

## Error handling

- [ ] Offline Filipino STT pack missing (`SpeechResult.languageUnavailable`): Lai displays and speaks a clear Filipino explanation (referencing Settings/offline speech pack) instead of silently failing or claiming offline STT works.
- [ ] Microphone permission denied: wake-word monitoring stays off and shows/speaks `ReplyTemplates.permissionDenied`.
- [ ] Database write failure when changing a setting: `SettingsController` does not crash; Lai replies with a polite error template.
- [ ] Unknown or low-confidence command offline: no unintended action executes; Lai replies politely (`ReplyTemplates.pakiulit` or clarification).

## UI / accessibility (every feature)

- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget

## Tests required

- [ ] **Unit (`test/services/nlp/`):** Offline command engine tests covering Filipino, English, Taglish, unseen synonyms, varied word orders, STT phonetic misrecognitions, negations, setting questions, ambiguous utterances, confidence tiers, wake-word stripping, and follow-up context resolution.
- [ ] **Repository / DB (`test/repositories/`):** Schema v11 → v12 migration and `wake_word_enabled` persistence across reload.
- [ ] **Controller (`test/controllers/`):** `LaiController`, `SettingsController`, `ShellController`, and wake-word coordination tests with fakes (`FakeTts`, `FakeSpeech`, `FakeFeedback`, `FakeAi`) verifying real state mutations, offline execution without AI calls, typed == spoken parity, follow-ups, and TTS/mic mutual exclusion.
- [ ] **Widget (`test/views/`):** Navigation via `LaiBubbleOverlay` (including popping back to tabs and `NAVIGATE_BACK`), Settings wake-word toggle at 360×740 and 2.2× text scale.
- [ ] **Architecture (`test/architecture/`):** `mvc_imports_test.dart` passes with zero layer violations.
- [ ] **Device test (📱):** Real Android device test with airplane mode ON verifying offline navigation, theme/text/volume/speed persistence across restart, wake-word activation, and actual on-device Filipino STT behavior.

## Definition of Done

- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] `IMPLEMENTATION_PLAN.md` phases all Completed; `AI_HANDOFF.md` updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone with internet disabled
- [ ] `PLAN/README.md` index row set to **Done**
