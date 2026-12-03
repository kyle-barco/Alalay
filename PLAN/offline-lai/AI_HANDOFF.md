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
- **Done (2026-12-03):** Phase 0 build check (`flutter build apk --debug` passes with `minSdk = 30`, Gradle heap lowered to 3 GB in `android/gradle.properties`). Phases 1–3 code: `LocalLlmService` + `EdgeAiLocalLlmService` + `EdgeAiEngine` + `NullLocalLlmService`, `AppConfig.localModel*`, `LaiController` (`_onPhoneAnswer` in the `unknown` branch and in `_everyday`), `SettingsController` model state, Settings "Offline na Lai" row, wiring in `app.dart`/`main.dart`, `FakeLocalLlm`. Tests: `local_llm_service_test` (12), Lai controller group "offline model on the phone" (7), settings controller group "offline model" (6). `flutter test` full run was green apart from two view test files that failed to compile only while another edit to `test/helpers/pump_app.dart` was half done; rerun after it settled: green. `flutter analyze`: no issues in this feature's files.
- **In progress:** none.
- **Remaining:** widget test for the Settings row (360×740, 2.2×; `pump_app.dart` has no `localLlm` argument yet); 📱 phone check (task 0.5): host the model file, set `LOCAL_MODEL_*` in `secrets.json`, download on Wi-Fi, airplane mode, ask 10 everyday questions; a final `flutter build apk --debug` with the finished code; `alalay-acceptance-check`.

## Next recommended action
User reviews and approves PRD.md and ACCEPTANCE_CRITERIA.md (set both to Approved), then start Phase 0 on a real phone.

## Decisions
- 2026-12-03: the model also answers when "Gamitin ang online AI" is off (it is private, nothing leaves the phone), and it answers any `unknown` sentence, not only "everyday_question". Names are not masked for the on-device model (PRD FR-6 skipped: nothing is sent anywhere).
- 2026-12-03: a model URL without a SHA-256 counts as "no model" (FR-3: a download is always checked).
- 2026-12-03: `flutter_edge_ai` needs a second package, `flutter_edge_ai_litertlm`, for the engine.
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
