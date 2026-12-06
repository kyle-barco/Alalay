# Offline Lai: AI handoff

| | |
|---|---|
| **Feature status** | Draft |
| **Current phase** | none (waiting for PRD approval) |
| **Last session** | 2026-12-06 |

## Context
On-device Gemma for everyday questions when Lai is offline. See [PRD.md](PRD.md), [ARCHITECTURE.md](ARCHITECTURE.md), [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md)
- [lai/AI_HANDOFF.md](../lai/AI_HANDOFF.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`, `gemini-firebase-ai-logic` (validator and null-on-failure pattern), `alalay-ai-diagnose` (key-in-build check, Gemini replay, model values, phone test matrix)

## Progress
- **Done (2026-12-03):** Phase 0 build check (`flutter build apk --debug` passes with `minSdk = 30`, Gradle heap lowered to 3 GB in `android/gradle.properties`). Phases 1–3 code: `LocalLlmService` + `EdgeAiLocalLlmService` + `EdgeAiEngine` + `NullLocalLlmService`, `AppConfig.localModel*`, `LaiController` (`_onPhoneAnswer` in the `unknown` branch and in `_everyday`), `SettingsController` model state, Settings "Offline na Lai" row, wiring in `app.dart`/`main.dart`, `FakeLocalLlm`. Tests: `local_llm_service_test` (12), Lai controller group "offline model on the phone" (7), settings controller group "offline model" (6). `flutter test` full run was green apart from two view test files that failed to compile only while another edit to `test/helpers/pump_app.dart` was half done; rerun after it settled: green. `flutter analyze`: no issues in this feature's files.
- **Done (2026-12-06):** model chosen and configured (see Decisions; now Qwen3 0.6B). `secrets.json` has `LOCAL_MODEL_URL/SHA256/BYTES`. `EdgeAiEngine` installs with the matching `ModelType` (now `qwen3`, see Decisions); thinking stays off. The file was downloaded on the PC and its size and SHA-256 match the catalog and the Hugging Face `X-Linked-ETag`.
- **Phone check 2026-12-06 (Galaxy A12 SM-A127F, Android 13, 3.7 GB RAM, Mali-G52), Qwen3 0.6B dynamic-int4:**
  - Settings download: 345 MB in about 214 s on Wi-Fi, SHA-256 checked, "Handa na po". Still installed after force-stop and two `adb install -r`.
  - Engine: LiteRT-LM on GPU OpenCL (all ops delegated), no crash and no out-of-memory.
  - Speed: cold first answer 27.9 s (load + GPU compile, over the 15 s `localAiTimeout`, so Lai fell back); warm 10–15 s.
  - **Quality: unusable.** Echoes the question or the previous turn with "Po," added ("Po, inaasul ang langit. Po, inaasul ang langit."). It passes `AiJsonValidator.reply` only because it contains "po".
  - Code added: `maxOutputTokens: 160` in `EdgeAiEngine.generate` (it ran past 15 s without it); privacy-safe timing, length and error-type logs in `EdgeAiEngine` and `EdgeAiLocalLlmService.reply`.
  - Online on the same phone: 7 Gemini turns ok (intent 1.1–1.4 s, reply 0.6–1.3 s), follow-up context ok. Airplane mode → Gemini fails in about 30 ms → rules. Airplane off → Gemini again.
- **Later 2026-12-06, more models on the same phone:** Qwen3-1.7B (977 MB) CPU warm 80–104 s; Qwen3.5-0.8B mixed48 (487 MB) CPU 43–98 s, GPU 19–30 s, Filipino unusable and repeats one answer from the 3rd turn. Full table in `alalay-ai-diagnose` SKILL.md. **Outcome: no model is usable on a 3.7 GB phone; `LOCAL_MODEL_*` left empty in `secrets.json`, so the Settings row is hidden and offline Lai = rules.** Code kept: `ModelType.qwen35` + `PreferredBackend.gpu` (both must match any future file), `maxOutputTokens: 160`, `AppConfig.localAiTimeout` 45 s, engine and validator logs.
- **Open decision (user):** ship no on-device model for now, or test Gemma 4 E2B on a 6 GB+ phone. Whatever is chosen, add an echo guard (drop a local reply that repeats the question or the previous turn) before shipping.
- **Remaining:** widget test for the Settings row (360×740, 2.2×; `pump_app.dart` has no `localLlm` argument yet); 📱 phone check (task 0.5): download on Wi-Fi, airplane mode, ask 10 everyday questions; a final `flutter build apk --debug` with the finished code; `alalay-acceptance-check`.

## Next recommended action
User reviews and approves PRD.md and ACCEPTANCE_CRITERIA.md (set both to Approved), then start Phase 0 on a real phone.

## Decisions
- 2026-12-06 (later): model switched to **Qwen3 0.6B dynamic-int4** so it fits low-end phones. The test Galaxy A12 has 3.7 GB RAM, too little for Gemma 4 E2B, and every smaller Gemma chat model is gated. `https://huggingface.co/litert-community/Qwen3-0.6B/resolve/e6687177e00897731e7716267eebd4eba0dde7c2/Qwen3-0.6B_dynamic_wi4b32_afp32.litertlm`, SHA-256 `03e7da1eb1108b50dffaa9bb52cc7bcbad2eb0c66ca990267f480c1e545d2856`, 344,671,744 bytes, Apache-2.0, not gated. Qwen3 lists Tagalog. `EdgeAiEngine` uses `ModelType.qwen3`. Values confirmed by the catalog, Hugging Face headers and a local SHA-256.
- 2026-12-06: (superseded) model = Gemma 4 E2B IT generic, `https://huggingface.co/litert-community/gemma-4-E2B-it-litert-lm/resolve/b3ca0d2f076785a8f4b2219ddbd2bdb99954eae1/gemma-4-E2B-it.litertlm`, SHA-256 `181938105e0eefd105961417e8da75903eacda102c4fce9ce90f50b97139a63c`, 2,588,147,712 bytes. Ungated and Apache-2.0, so the app downloads from Hugging Face directly (no token, no re-hosting). Replaces Gemma 3 1B (gated, 557 MB, mostly English). Needs about 6 GB+ RAM.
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
