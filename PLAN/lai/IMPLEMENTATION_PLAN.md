# Alalay Chatbot (Lai) & AI Layer: implementation plan

| | |
|---|---|
| **Status** | Approved (2026-11-30) |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 1 starts |
| **Last updated** | 2026-12-02 |

## Phase overview

| # | Phase | Status | Depends on | PRD IDs |
|---|---|---|---|---|
| 1 | AI Service Abstraction, Prompts, Validator & Interaction Repository | Completed | none | CH-06, CH-10, BA-06, CC-05, CC-06, NF-10 |
| 2 | Gemini AI Service & NullAiService Fallback | Completed | 1 | NF-02, NF-15 |
| 3 | Lai Controller Multi-turn & Everyday Questions Integration | Completed | 2 | CH-06, CH-10, CC-03, CC-04 |
| 4 | Basahin Document Q&A Integration | Completed | 2 | BA-06, CC-05 |
| 5 | DI Wiring, App Configuration & System Verification | Completed | 3, 4 | NF-14 |
| 6 | Online/offline chat: Gemini REST, saved history, chat UX | Completed (phone check open) | 5 | CH-06, CH-10, CH-12, CC-04–CC-06, NF-02, NF-07 |

---

## Phase 1: AI Service Abstraction, Prompts, Validator & Interaction Repository

**Objective:** Define the core AI service contract, prompts and response schemas, JSON validation logic, and interaction logging repository.

**Files:**
- `lib/models/ai_interaction.dart` (new)
- `lib/models/document_answer.dart` (new)
- `lib/config/prompts.dart` (new)
- `lib/services/ai/ai_service.dart` (new)
- `lib/services/ai/ai_json_validator.dart` (new)
- `lib/repositories/ai_interaction_repository.dart` (new)
- `test/services/ai/ai_json_validator_test.dart` (new)
- `test/repositories/ai_interaction_repository_test.dart` (new)

**Tasks:**
- [x] 1.1 Create `AiInteraction` model matching `ai_interactions` table schema.
- [x] 1.2 Create `DocumentAnswer` model.
- [x] 1.3 Create `lib/config/prompts.dart` with `firebase_ai` `Schema`s, system instructions, and injection-safe wrapper.
- [x] 1.4 Define abstract `AiService` interface with `extractIntent`, `answerDocumentQuestion`, `phraseEverydayReply`.
- [x] 1.5 Implement `AiJsonValidator` (parsing intent/document JSON, enforcing no-dose and valid dates).
- [x] 1.6 Implement `AiInteractionRepository` (logging and daily cap counting).
- [x] 1.7 Add unit tests for validator and repository.

---

## Phase 2: Gemini AI Service & NullAiService Fallback

**Objective:** Implement the concrete `GeminiAiService` using `firebase_ai` 5.2.0, App Check, strict 8s timeouts, daily rate cap, and `NullAiService`.

**Files:**
- `lib/services/ai/null_ai_service.dart` (new)
- `lib/services/ai/gemini_service.dart` (new)
- `test/services/ai/gemini_service_test.dart` (new)

**Tasks:**
- [x] 2.1 Implement `NullAiService` that safely returns null for all methods.
- [x] 2.2 Implement `GeminiAiService` with three `GenerativeModel` instances, `timeout(AppConfig.aiTimeout)`, rate limiter, and error catch-to-null.
- [x] 2.3 Add tests verifying failure-to-null behavior and timeout handling.

---

## Phase 3: Lai Controller Multi-turn & Everyday Questions Integration

**Objective:** Wire `AiService` into `LaiController` to support context follow-ups (`CH-06`) and everyday questions (`CH-10`) with fallback to offline rules.

**Files:**
- `lib/controllers/lai_controller.dart` (edit)
- `test/controllers/lai_controller_test.dart` (edit)

**Tasks:**
- [x] 3.1 Inject `AiService` and `AiInteractionRepository` into `LaiController`.
- [x] 3.2 Track rolling context history (up to 3 turns) and build prompt.
- [x] 3.3 Route `everyday_question` intent to spoken reply with "po" (≤ 3 sentences).
- [x] 3.4 Support contextual multi-turn resolution (e.g. *"Eh yung susi?"* -> recall intent).
- [x] 3.5 Ensure offline rules fallback when AI returns null or times out.
- [x] 3.6 Update controller tests to cover `CH-06` and `CH-10`.

---

## Phase 4: Basahin Document Q&A Integration

**Objective:** Wire `AiService` into `BasahinController.ask()` to answer general questions from scanned document content (`BA-06`).

**Files:**
- `lib/controllers/basahin_controller.dart` (edit)
- `test/controllers/basahin_controller_test.dart` (edit)

**Tasks:**
- [x] 4.1 Inject `AiService` into `BasahinController`.
- [x] 4.2 In `ask()`, attempt AI document Q&A when offline regex rules do not match.
- [x] 4.3 Validate `quotedLine` against document lines using `TextMatcher` (anti-hallucination).
- [x] 4.4 Fall back to reading whole text when AI returns null or verification fails.
- [x] 4.5 Update `basahin_controller_test.dart` to verify AI Q&A and anti-hallucination check.

---

## Phase 5: DI Wiring, App Configuration & System Verification

**Objective:** Wire all services and repositories in `app.dart` and `main.dart`, format, analyze, and run all test suites.

**Files:**
- `lib/app.dart` (edit)
- `lib/main.dart` (edit)
- `test/helpers/fakes.dart` (edit)
- `PLAN/lai/AI_HANDOFF.md` (edit)
- `PLAN/README.md` (edit)

**Tasks:**
- [x] 5.1 Wire `AiInteractionRepository` and `AiService` into `lib/app.dart`.
- [x] 5.2 Add safe Firebase initialization in `lib/main.dart` with `NullAiService` fallback.
- [x] 5.3 Update test fakes in `test/helpers/fakes.dart`.
- [x] 5.4 Run `flutter analyze` (assert 0 issues) and `flutter test` (assert all passing).
- [x] 5.5 Update `PLAN/lai/AI_HANDOFF.md` and `PLAN/README.md`.

---

## Phase 6: Online/offline chat (2026-12-02)

**Objective:** Make Lai reach Gemini with the developer API key, keep working offline with answers from the phone, and keep the conversation across restarts and network changes. Replaces the Firebase path of phases 2 and 5.

**Files:** `lib/services/ai/gemini_client.dart` (new), `lib/services/nlp/{name_mask,local_questions}.dart` (new), `lib/models/lai_message.dart` (new), `lib/repositories/chat_repository.dart` (new), `lib/services/ai/{ai_service,gemini_service,null_ai_service,ai_json_validator}.dart`, `lib/config/{prompts,app_config}.dart`, `lib/services/database/schema.dart`, `lib/controllers/{lai_controller,basahin_controller}.dart`, `lib/views/screens/lai/lai_screen.dart`, `lib/views/widgets/mic_bar.dart`, `lib/utils/{strings_fil,reply_templates}.dart`, `lib/{main,app}.dart`, `pubspec.yaml`, `.gitignore`, `secrets.example.json`.

**Tasks:**
- [x] 6.1 `HttpGeminiClient` (dart:io, key in `x-goog-api-key`), `GeminiAiService` on top of it; schemas as plain JSON; Firebase packages and init removed.
- [x] 6.2 `AiService.reachable()`; everyday replies get the chat as multi-turn context; reply guard (po, no dose, ≤ 3 sentences).
- [x] 6.3 `NameMask` used before every Gemini call in Lai and Basahin.
- [x] 6.4 `LocalQuestions` answered from the clock and reminders, online or offline.
- [x] 6.5 Schema v7 `chat_messages`, `LaiMessage` model, `ChatRepository` (newest 100, wiped with everything else).
- [x] 6.6 Controller: busy guard, thinking flag, fallback tag, failed + retry, Bagong usapan, history load.
- [x] 6.7 Screen: Online/Offline status, thinking bubble, offline tag, Subukan ulit, Mag-type row.
- [x] 6.8 Tests: client, service, mask, local questions, repository, migration, controller, screen at 2.2×.
- [ ] 6.9 Phone check with a real key (see AI_HANDOFF).
