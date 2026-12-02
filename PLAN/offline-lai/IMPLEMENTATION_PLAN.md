# Offline Lai: implementation plan

| | |
|---|---|
| **Status** | Draft |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 0 starts |
| **Last updated** | 2026-12-02 |

## Phase overview

| # | Phase | Status | Depends on | PRD IDs |
|---|---|---|---|---|
| 0 | Spike: plugin, minSdk, build, phone check | Not Started | approval | CH-10 |
| 1 | Service + config + fake | Not Started | 0 | CH-10, FR-3, FR-4, FR-5 |
| 2 | Controllers | Not Started | 1 | CH-10, CH-11, CC-05, FR-1 |
| 3 | Settings view + wiring | Not Started | 2 | FR-2 |
| 4 | Tests and docs | Not Started | 3 | all |

---

## Phase 0: spike

**Objective:** prove the plugin builds in this project and that Gemma 3 1B gives usable Filipino answers fast enough on a target phone.

**Files:**
- `pubspec.yaml`, `pubspec.lock` (edit)
- `android/app/build.gradle.kts` (edit, line 22: `minSdk = 30`)
- `android/app/src/main/AndroidManifest.xml` (edit, add `INTERNET` if missing)

**Tasks:**
- [ ] 0.1 `flutter pub add flutter_edge_ai crypto`. A trial on 2026-12-02 resolved `flutter_edge_ai 2.8.0` cleanly against this SDK and moved `crypto 3.0.8` from transitive to direct. New transitive packages: `background_downloader`, `connectivity_plus`, `shared_preferences`, `large_file_handler`, `mutex`, `genai_primitives` and others (23 changes). The trial was reverted.
- [ ] 0.2 Set `minSdk = 30` and add the `INTERNET` permission. The plugin is arm64-v8a only.
- [x] 0.3 Read the plugin source in the pub cache (done 2026-12-02). Confirmed in `flutter_edge_ai 2.8.0`: `initialize({inferenceEngines, huggingFaceToken, ...})`, `installModel({modelType, fileType})` → builder with `.fromNetwork(url, token:)`, `.withProgress`, `.install({activate = true})` → `InferenceInstallation` (its `spec.name` is the id for `isModelInstalled(id)` / `uninstallModel(id)`), `getActiveModel({maxTokens, preferredBackend, ...})`, `InferenceModel.openChat({systemInstruction, temperature, maxOutputTokens, ...})`, `addQueryChunk`, `generateChatResponseAsync()`. **Correction:** the core package registers no engine; `LiteRtLmEngine` comes from the separate package `flutter_edge_ai_litertlm` (added to pubspec). Original checklist:
  - `FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()])` in `main()`
  - `FlutterEdgeAi.installModel(modelType: ModelType.gemmaIt, fileType: ModelFileType.litertlm).fromNetwork(url).withProgress(cb).install()`
  - `FlutterEdgeAi.getActiveModel(maxTokens: ..)` → `model.openChat()`
  - `chat.addQueryChunk(Message.text(text: .., isUser: true))` (`isUser` defaults to false)
  - `chat.generateChatResponseAsync()` stream of `TextResponse.token`
  - the calls to check whether a model is installed and to delete it, and where the file is stored (needed for the SHA-256 check)
  - `createSession()`/`createChat()` are deprecated; don't use them.
- [ ] 0.4 (first try 2026-12-02: the Gradle daemon was killed by the JVM, "insufficient memory ... mmap failed", after about 15 minutes; not a plugin error. The plugin's native libs downloaded and passed their checksum. Retry with more free RAM.) `flutter build apk --debug` passes. If the plugin needs Kotlin/AGP changes beyond minSdk, stop and report.
- [ ] 0.5 📱 Install the model on a test phone, ask 10 everyday questions in airplane mode, and record in AI_HANDOFF.md: seconds per answer, how many answers were usable Filipino, and how many contained "po".
- [ ] 0.6 Go / no-go with the user.

**Outcome:** measured latency and quality. Stop here if they're unusable.

---

## Phase 1: service

**Objective:** an on-device reply service with the same null-on-failure contract as `AiService`.

**Files:**
- `lib/services/ai/local_llm_service.dart` (new)
- `lib/services/ai/null_local_llm_service.dart` (new)
- `lib/config/app_config.dart` (edit)
- `secrets.example.json` (edit)
- `test/helpers/fakes.dart` (edit)
- `test/services/ai/local_llm_service_test.dart` (new)

**Tasks:**
- [ ] 1.1 `abstract class LocalLlmService { Future<bool> installed(); Future<bool> download({void Function(double)? onProgress}); Future<void> remove(); Future<String?> reply(String question, {List<GeminiTurn> history}); }`
- [ ] 1.2 `NullLocalLlmService`: `installed` false, `download` false, `reply` null (used when the build has no model URL, like `NullAiService`).
- [ ] 1.3 `EdgeAiLocalLlmService`, with the plugin calls behind a small `LocalEngine` interface so tests don't need the native plugin:
  - `download`: installs from `AppConfig.localModelUrl` with progress, then checks SHA-256 (`package:crypto`) against `AppConfig.localModelSha256`. On a mismatch it removes the model and returns false.
  - `reply`: system prompt `Prompts.everydayReplyInstruction` plus the last `AppConfig.chatContextTurns` turns. Collects the token stream under `AppConfig.localAiTimeout`, then runs `AiJsonValidator.reply` on the text ([ai_json_validator.dart:28](../../lib/services/ai/ai_json_validator.dart)). Any exception or timeout returns null.
- [ ] 1.4 `AppConfig`: `localModelUrl`, `localModelSha256` (`String.fromEnvironment`), `localModelBytes` (`int.fromEnvironment`, shown in Settings), `localAiTimeout = Duration(seconds: 15)`. Add the three keys to `secrets.example.json`.
- [ ] 1.5 `FakeLocalLlm implements LocalLlmService` in fakes.dart (settable reply, a record of the questions it was asked, an installed flag).

**Architecture notes:** a service, so it imports only models, config and other services. It must not log the model URL's token parameters or the user's question text.

**Tests / validation:**
- [ ] checksum mismatch → model removed, `download` false
- [ ] engine throws → `reply` null; engine slower than the timeout → null
- [ ] reply with a dose or without "po" → null (validator)
- [ ] `flutter analyze` clean · `flutter test` green

---

## Phase 2: controllers

**Objective:** Lai uses the model offline only for everyday questions; Settings can download and remove the model.

**Files:**
- `lib/controllers/lai_controller.dart` (edit)
- `lib/controllers/settings_controller.dart` (edit)
- `test/controllers/lai_controller_test.dart` (edit)
- `test/controllers/settings_controller_test.dart` (edit or new)

**Tasks:**
- [ ] 2.1 `LaiController` gets a constructor param `this.local = const NullLocalLlmService()`.
- [ ] 2.2 Add one helper, `Future<String?> _offlineAnswer(String text, List<GeminiTurn> history)`, which calls `local.reply`. Call it from two places:
  - `_everyday`, when Gemini was not used or returned null, before the `offlineNeedInternet`/`aiFailed` reply
  - the `IntentType.unknown` branch when `_turnFallback` is true, because the offline rules never emit `everydayQuestion`

  A non-null result goes to `_lai(reply)`, keeping the "Offline na sagot" tag through `_turnFallback`. When `onlineAi` is off, `_turnFallback` is false, so the unknown branch keeps "pakiulit". Decide in review whether the model should answer there too.
- [ ] 2.3 Leave the SafetyRules → LocalQuestions → parser order and the recall path untouched (CC-04: "ano/sino" recall misses stay "wala po akong natandaan").
- [ ] 2.4 `SettingsController` gets `modelInstalled`, `modelDownloading` and `modelProgress`, plus `downloadModel()` and `removeModel()`. Use its own disposed-guarded `_notify()`, because it doesn't use `SpokenReplyMixin`. Errors are caught as in `setThemeMode` (log, then return false). Check `installed()` once at construction.

**Tests / validation:**
- [ ] offline + fake answers → reply shown and tagged fallback
- [ ] offline + fake returns null → `ReplyTemplates.offlineNeedInternet` with "Subukan ulit"
- [ ] urgent and medical phrases → the fake was never asked
- [ ] save/recall phrases offline → the fake was never asked
- [ ] Settings: download success, failure, progress updates, remove
- [ ] `flutter test test/architecture/`

---

## Phase 3: view and wiring

**Objective:** a helper can download the model from Settings; the app passes the service everywhere it's needed.

**Files:**
- `lib/views/screens/settings/` (edit; the Settings screen file)
- `lib/utils/strings_fil.dart`, `lib/utils/reply_templates.dart` (edit)
- `lib/config/theme.dart` (only if a new token is needed)
- `lib/app.dart`, `lib/main.dart` (edit)
- `test/views/` Settings test (edit or new)

**Tasks:**
- [ ] 3.1 Add the "Offline na Lai" row:
  - not installed: size from `localModelBytes`, a "Wi-Fi po ang gamitin" note, Download
  - downloading: progress and Cancel
  - installed: "Handa na" and Delete, with the usual confirm
  - hidden when `AppConfig.localModelUrl` is empty
  - all strings from `StringsFil`, `Semantics` on every control, 64 dp targets
- [ ] 3.2 `app.dart`: add `Provider<LocalLlmService>(create: (_) => localLlm ?? const NullLocalLlmService())` next to `Provider<AiService>` (line 119), and pass it to `LaiController` (line 240 area) and `SettingsController`. Add an `AlalayApp.localLlm` field like `ai`.
- [ ] 3.3 `main.dart`: when `AppConfig.localModelUrl` is set, call `FlutterEdgeAi.initialize(...)` and build `EdgeAiLocalLlmService`, inside try/catch with a log so a plugin failure never blocks startup.
- [ ] 3.4 Widget test at 360×740 and 2.2× text for all three row states.

**Outcome:** works end to end. Stop for the phone check in airplane mode.

---

## Phase 4: tests and docs

- [ ] 4.1 Run `dart format lib/ test/`, `flutter analyze`, `flutter test`, `flutter test test/architecture/`, `flutter build apk --debug`, and the `check_replies.py` safety script.
- [ ] 4.2 CLAUDE.md: minSdk 30, `LocalLlmService` in the "already split" list, a short offline-AI note in the Gemini section, `localModel*` keys in secrets.
- [ ] 4.3 `.github/ai-review/project_rules.md` in step with CLAUDE.md.
- [ ] 4.4 `PLAN/lai/PRD.md`: add a CH-10 note that offline answers now come from the on-device model when it's installed.
- [ ] 4.5 Tick this file, update AI_HANDOFF.md, and set the PLAN/README.md row to "Built, check pending". Run `alalay-acceptance-check`, then stop for the user's phone check.

PR note: this touches Gradle, pubspec, the manifest and the AI layer, which are protected paths, so a human has to merge it.
