# Alalay Chatbot (Lai) & AI Layer: architecture

| | |
|---|---|
| **Status** | Approved (2026-11-30) |
| **Tier** | L |
| **PRD IDs** | CH-01–CH-12, BA-06, CC-03–CC-06, NF-02, NF-10 |
| **Last updated** | 2026-11-30 |

## Components

| Layer | Class | File | New / existing | Responsibility |
|---|---|---|---|---|
| Model | `AiInteraction` | `lib/models/ai_interaction.dart` | New | Plain Dart model for `ai_interactions` table |
| Model | `ParsedIntent` | `lib/models/parsed_intent.dart` | Existing | Value object representing parsed intent + entities |
| Model | `DocumentAnswer` | `lib/models/document_answer.dart` | New | Value object representing verified answer from OCR text |
| Repository | `AiInteractionRepository` | `lib/repositories/ai_interaction_repository.dart` | New | SQL logger for AI tasks & daily usage cap queries |
| Config | `Prompts` | `lib/config/prompts.dart` | New | System instructions, `firebase_ai` JSON Schemas, safe document wrapper |
| Service | `AiJsonValidator` | `lib/services/ai/ai_json_validator.dart` | New | Safe parsing of JSON to models; rejects doses and invalid dates |
| Service | `AiService` | `lib/services/ai/ai_service.dart` | New | Abstract AI interface: `extractIntent`, `answerDocumentQuestion`, `phraseEverydayReply` |
| Service | `GeminiAiService` | `lib/services/ai/gemini_service.dart` | New | Concrete `firebase_ai` implementation with App Check, timeout & fallback to null |
| Service | `NullAiService` | `lib/services/ai/null_ai_service.dart` | New | Safe no-op implementation when Firebase is unconfigured or offline |
| Controller | `LaiController` | `lib/controllers/lai_controller.dart` | Existing (edit) | Injects `AiService`; handles multi-turn follow-ups (`CH-06`), everyday questions (`CH-10`), and offline fallback |
| Controller | `BasahinController` | `lib/controllers/basahin_controller.dart` | Existing (edit) | Injects `AiService`; answers open questions (`BA-06`) quoting document text verified by `TextMatcher` |
| View | `LaiScreen` | `lib/views/screens/lai/lai_screen.dart` | Existing | Push-to-talk UI, chat history, Oo/Hindi confirm card, urgent alerts |
| View | `BasahinScreen` | `lib/views/screens/basahin/basahin_screen.dart` | Existing | Document camera, highlighted reading, question asking |

## Main flow (Online with Offline Fallback)

```mermaid
sequenceDiagram
    actor Senior
    participant View as LaiScreen / BasahinScreen
    participant Controller as LaiController / BasahinController
    participant Safety as SafetyRules
    participant AI as AiService (Gemini)
    participant Offline as OfflineParser / DocumentRules
    participant Repo as MemoryRepo / ReminderRepo / AiLog

    Senior->>View: Speaks phrase / question
    View->>Controller: user spoken input
    Controller->>Safety: check(text)
    alt Safety verdict is medical or urgent
        Safety-->>Controller: verdict
        Controller->>View: Refusal / Urgent alert sheet (no AI called)
    else Safety is normal
        Controller->>AI: query with timeout (8s)
        alt AI succeeds & passes validator
            AI->>Repo: log AI success in ai_interactions
            AI-->>Controller: ParsedIntent / DocumentAnswer
        else AI times out, errors, cap reached, or unconfigured
            AI->>Repo: log fallback
            Controller->>Offline: parse offline rules (CH-12)
            Offline-->>Controller: fallback result
        end
        alt Intent needs confirmation (save, edit, delete, reminder)
            Controller->>View: Spoken repeat-back + Oo/Hindi card (CC-03)
            Senior->>View: "Oo"
            View->>Controller: confirm()
            Controller->>Repo: write to database
        else Recall or everyday question or document answer
            Controller->>View: Spoken reply with "po" (CC-02)
        end
    end
```

## State & Context Handling

- `LaiController` maintains a rolling memory-only context of the last 3 turns (`AppConfig.chatContextTurns = 3`) to power follow-up queries like *"Eh yung susi?"* (`CH-06`).
- No personal user name or raw audio is ever sent (`CC-06`). Senior names are masked as `[PANGALAN]`.

## DI wiring (`lib/app.dart`)

```dart
// Services:
Provider<AiService>(
  create: (c) => geminiAiService ?? const NullAiService(),
),

// Repositories:
Provider<AiInteractionRepository>(
  create: (c) => AiInteractionRepository(c.read<AppDatabase>(), c.read<Clock>()),
),

// Controllers:
ChangeNotifierProvider<LaiController>(
  create: (c) => LaiController(
    ai: c.read<AiService>(),
    aiLogs: c.read<AiInteractionRepository>(),
    // ...existing dependencies
  ),
),
ChangeNotifierProvider<BasahinController>(
  create: (c) => BasahinController(
    ai: c.read<AiService>(),
    aiLogs: c.read<AiInteractionRepository>(),
    // ...existing dependencies
  ),
),
```

## Privacy & Lock Scope
- Lai and Basahin are never PIN-locked (CLAUDE.md privacy rule 4).
- Untrusted document data is wrapped with delimiters `<<<DOCUMENT>>>` to prevent prompt injection.
- Doses are strictly banned and rejected by `AiJsonValidator` before reaching the application state.
