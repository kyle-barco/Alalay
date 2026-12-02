# Pakinggan (Caption Mode): acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-12-02) |
| **Last updated** | 2026-12-02 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| CH-13 | Could | The other person's speech appears as large captions and "I-save ito" stores it as a conversation note | `pakinggan_controller_test.dart`, `pakinggan_screen_test.dart` | ☑ |

## Edge cases
- [ ] Microphone permission denied or speech unavailable: shows clear Filipino guidance without crashing.
- [ ] Silence / `noMatch` during continuous listening: continues listening smoothly without erroring out.
- [ ] Empty transcript: "I-save ito" is disabled or informs the user there is nothing to save yet.
- [ ] Controller disposed mid-listen: stops speech service cleanly (`safeNotify`).

## UI / accessibility
- [ ] Large, high-contrast caption text respecting `AppSettings` text scale (`2.2×` on `360×740` without overflow, NF-07).
- [ ] Tappable targets ≥ `AlalayTheme.minButtonHeight` (NF-06).
- [ ] Text from `StringsFil` / `ReplyTemplates` only; no inline strings.

## Definition of Done
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` (incl. `test/architecture/`) all pass.
- [ ] `PLAN/pakinggan/IMPLEMENTATION_PLAN.md` phases Completed; `AI_HANDOFF.md` updated.
- [ ] User confirmed on a real phone before setting `PLAN/README.md` to **Done**.
