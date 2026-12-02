# Offline Lai: AI handoff

| | |
|---|---|
| **Feature status** | Draft |
| **Current phase** | none (waiting for PRD approval) |
| **Last session** | 2026-12-02 |

## Context
On-device Gemma for everyday questions when Lai is offline. See [PRD.md](PRD.md), [ARCHITECTURE.md](ARCHITECTURE.md), [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md)
- [lai/AI_HANDOFF.md](../lai/AI_HANDOFF.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`, `gemini-firebase-ai-logic` (validator and null-on-failure pattern)

## Progress
- **Done:** planning docs written; IMPLEMENTATION_PLAN detailed per phase. A dependency trial (`flutter pub add flutter_edge_ai crypto`) resolved cleanly with 2.8.0 and was reverted with `flutter pub remove`.
- **In progress:** none. No code in `lib/`, `test/` or `android/` has changed.
- **Remaining:** Phases 0–4.

## Next recommended action
User reviews and approves PRD.md and ACCEPTANCE_CRITERIA.md (set both to Approved), then start Phase 0 on a real phone.

## Decisions
- 2026-12-02: engine `flutter_edge_ai` (flutter_gemma is discontinued), Gemma 3 1B IT.
- 2026-12-02: model downloaded once from the group's own URL with SHA-256; no Hugging Face token.
- 2026-12-02: everyday questions only; rules keep saving, recall, reminders, safety.
- 2026-12-02: raise minSdk 29 → 30.

## Blockers and open questions
See PRD.md open questions 1–3 (model host, acceptable latency, Filipino quality).

## Known issues
- flutter_edge_ai API names come from its pub.dev page only; verify them against the source in Phase 0 (task 0.3).
- `AiJsonValidator.reply` drops replies without "po". A 1B model may often leave it out, which would show the old "need internet" sentence. Measure this in task 0.5 before changing anything.
- flutter_edge_ai adds about 20 transitive packages (`background_downloader`, `connectivity_plus`, `shared_preferences` and others).

## Files touched
`PLAN/offline-lai/*`, `PLAN/README.md`.

## Validation
```bash
dart format lib/ test/
flutter analyze
flutter test
flutter test test/architecture/
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```
