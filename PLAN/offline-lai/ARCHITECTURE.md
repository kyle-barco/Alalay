# Offline Lai: architecture

| | |
|---|---|
| **Last updated** | 2026-12-02 |

## Components

| Layer | Class | File | New / existing | Responsibility |
|---|---|---|---|---|
| Service | `LocalLlmService` (abstract) | `lib/services/ai/local_llm_service.dart` | new | installed / download / remove / reply |
| Service | `EdgeAiLocalLlmService` | same | new | flutter_edge_ai engine, SHA-256 check, timeout, validator |
| Service | `NullLocalLlmService` | `lib/services/ai/null_local_llm_service.dart` | new | no model URL in build → always null |
| Config | `AppConfig.localModelUrl/Sha256/Bytes`, `localAiTimeout` | `lib/config/app_config.dart` | edit | build-time values |
| Controller | `LaiController` | `lib/controllers/lai_controller.dart` | edit | calls the model offline for everyday questions |
| Controller | `SettingsController` (or `OfflineModelController` if it grows) | `lib/controllers/` | edit/new | installed, progress, download, remove |
| View | Settings "Offline na Lai" row | `lib/views/screens/settings/` | edit | download UI |
| Strings | `StringsFil`, `ReplyTemplates` | `lib/utils/` | edit | labels and spoken messages |

## Main flow

```mermaid
sequenceDiagram
    actor Senior
    participant Lai as LaiController
    participant Rules as Safety/Local/Parser
    participant AI as AiService (Gemini)
    participant LLM as LocalLlmService
    Senior->>Lai: general question (offline)
    Lai->>Rules: safety, local questions, intent rules
    Rules-->>Lai: unknown / everyday
    Lai->>AI: only if reachable
    AI-->>Lai: null
    Lai->>LLM: reply(question, history)
    LLM-->>Lai: text or null
    Lai-->>Senior: caption + voice (Offline na sagot) or "need internet"
```

## State
Model state: `notInstalled → downloading(progress) → installed`; failure returns to `notInstalled` with an error message. Lai chat state is unchanged.

## DI wiring (`lib/app.dart`)
`Provider<LocalLlmService>(create: (_) => localLlm ?? const NullLocalLlmService())` next to `Provider<AiService>`; `LaiController` and the settings controller read it. Concrete service is built in `lib/main.dart` beside the Gemini block when `AppConfig.localModelUrl` is set.

## Navigation
None; the Settings route exists.

## External / platform integration
`flutter_edge_ai` (LiteRT-LM engine); `minSdk = 30`; arm64-v8a only; `INTERNET` permission in the main manifest for the download. Model stored in app-private storage, never logged. No data leaves the phone at inference time.

## Decisions
- Rules stay first and own all writes; the model only phrases everyday answers (CC-04, CC-05).
- Same null-on-failure contract as `AiService`, so controllers need no new error paths.
- Model hosted by the group, not Hugging Face, so no token is compiled into the APK.
