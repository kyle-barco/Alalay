# Offline Lai: acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-12-02) |
| **Last updated** | 2026-12-02 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| CH-10 | Should | Online, simple questions get a short answer with "po"; offline the app says internet is needed (**changed by this feature:** offline answers on-device once the model is installed; the old sentence stays when it is not) | `lai_controller_test` offline-model cases; phone check | ☐ |
| CH-11 | Must | "Masakit ang dibdib ko" or "Nahihilo ako" shows large "Tawagan ang pamilya" and "911" buttons within 1 second, online or offline; the app never dials by itself | `lai_controller_test` urgent never reaches model | ☐ |
| CH-12 | Must | "Tandaan mo ...", "nasa ...", "Nasaan ...?", "Nakainom na ba ...?", "naka-lock" and "napatay" work in airplane mode | existing rules tests unchanged | ☐ |
| CC-05 | Must | Dose, diagnosis and medicine-recommendation questions get a kind refusal and a referral, both online and offline, in 100% of guarded test phrases | `lai_controller_test` medical never reaches model | ☐ |

## Feature requirements

| ID | Criterion | Evidence | Status |
|---|---|---|---|
| FR-1 | Offline, model installed, "Paano magluto ng adobo?" → reply from the model tagged "Offline na sagot" | controller test + phone | ☐ |
| FR-2 | Settings shows "Offline na Lai" with size, download, progress, cancel, delete | widget test 360×740 and 2.2× | ☐ |
| FR-3 | Wrong SHA-256 → file deleted, error shown, row back to "not installed" | `local_llm_service_test` | ☐ |
| FR-4 | Reply containing a dose pattern or empty is dropped → "internet is needed" reply | controller + service test | ☐ |
| FR-5 | Model slower than `localAiTimeout` → "internet is needed" reply with "Subukan ulit" | service test (fake delay) | ☐ |

## User flows
1. Helper opens Settings → "Offline na Lai" → Download on Wi-Fi → progress → "Handa na".
2. Senior, airplane mode, asks a general question → Lai thinks → caption + voice answer with "po", "Offline na sagot" tag.
3. Senior, airplane mode, "Nasaan ang susi ko?" → rules recall (model not used).

## Edge cases
- [ ] Model not installed → old "Wala pong internet" reply
- [ ] Download interrupted or cancelled → partial file removed
- [ ] Not enough storage → clear message, nothing left behind
- [ ] Model fails to load (old phone, low RAM) → reply as if not installed, no crash
- [ ] Online with Gemini failing → local model is tried before `aiFailed`
- [ ] No model URL in the build → Settings row hidden

## Error handling
- [ ] Download failure, checksum failure and model failure each give a `ReplyTemplates` message; no unhandled exception reaches the UI

## UI / accessibility (every feature)
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only; no inline strings
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06)
- [ ] No overflow at text scale 2.2× on a 360×740 surface (NF-07)
- [ ] `Semantics` on every interactive widget

## Tests required
- [ ] `test/controllers/lai_controller_test.dart`: model answer, model null, timeout, urgent/medical never reach model, dose filtered
- [ ] `test/services/ai/local_llm_service_test.dart`: checksum mismatch, null on exception
- [ ] `test/views/` Settings row at 360×740 and 2.2×
- [ ] `flutter test test/architecture/`

## Definition of Done
- [ ] All Must rows above are ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` skill run; report shown to the user
- [ ] User confirmed the 📱 rows on a real phone in airplane mode
- [ ] PLAN/README.md index row set to **Done**
