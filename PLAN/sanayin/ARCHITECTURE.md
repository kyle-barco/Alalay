# Sanayin: architecture

| | |
|---|---|
| **Status** | Draft |
| **Last updated** | 2026-11-26 |

## Components

| Layer | Class | File | New / existing | Responsibility |
|---|---|---|---|---|
| Model | `PracticeItem` | `lib/models/practice_item.dart` | existing | Leitner transitions (`afterCorrect`, `afterWrong`, `postpone`, `retire`) |
| Model | `PracticeLog` | `lib/models/practice_log.dart` | edit | Add `box` (SA-09) |
| Service (pure) | `PracticeQuestionBuilder` | `lib/services/nlp/practice_question_builder.dart` | **new** | Memory → question + keywords from fixed templates; applies SA-04 rules; no AI |
| Service (pure) | `TextMatcher` | `lib/services/nlp/text_matcher.dart` | existing | `answerMatches` for SA-06 |
| Service | `NotificationService` | `lib/services/notification_service.dart` | edit | Daily practice alarm + tap payload |
| Repository | `PracticeRepository` | `lib/repositories/practice_repository.dart` | edit | `addLog` stores box; sync items from memories; retire expired |
| Repository | `MemoryRepository` | `lib/repositories/memory_repository.dart` | existing | Source of memories; already retires practice items on edit/delete |
| Controller | `SanayinController` | `lib/controllers/sanayin_controller.dart` | **new** | Session state machine; speaks via `SpokenReplyMixin` |
| View | `SanayinScreen` | `lib/views/screens/sanayin/sanayin_screen.dart` | **new** | Question, caption, answer controls |

## Main flow

```mermaid
sequenceDiagram
    actor Senior
    participant Alarm as NotificationService
    participant View as SanayinScreen
    participant Ctl as SanayinController
    participant Repo as PracticeRepository
    Alarm-->>Senior: daily alert at practice time
    Senior->>View: tap (opens /sanayin)
    View->>Ctl: start()
    Ctl->>Repo: syncFromMemories(now), dueItems(now, 3)
    Ctl-->>View: invitation spoken + caption
    Senior->>View: Oo / Mamaya na lang
    loop each due item (max 3)
        Ctl-->>View: question spoken + caption
        Senior->>View: voice or typed answer / Hindi ko po maalala
        Ctl->>Ctl: TextMatcher.answerMatches
        Ctl->>Repo: update item + addLog(box, result) in one transaction
        Ctl-->>View: kind feedback
    end
    Ctl-->>View: retest missed items once, then closing line
```

## State
`SanayinController` exposes: `phase` (idle, invited, asking, feedback, retest, done, nothingDue), `current` (item + question text), `remaining` count, plus `SpokenReplyMixin` caption/isSpeaking. No score or percentage field exists by design (SA-07). The session queue and retest list live in memory only; unanswered items stay due in the database, so a killed app loses nothing (NF-11).

## DI wiring (`lib/app.dart`)
- `PracticeRepository` is already provided (`app.dart:128`).
- Add `ChangeNotifierProvider<SanayinController>` after the Paalala controller, with `PracticeRepository`, `MemoryRepository`, `NotificationService`, `SettingsController`, `Clock`, `TtsService`, `SpeechService`, `FeedbackService` (same set Paalala uses); `PracticeQuestionBuilder` and `TextMatcher` are plain constants, not providers.

## Navigation
- `AppRoutes.sanayin` (`/sanayin`) currently returns `ComingSoonScreen` ([app_routes.dart:46](../../lib/routes/app_routes.dart)); point it at `SanayinScreen`.
- Notification tap uses `AppRoutes.navigatorKey`, like Paalala. `NotificationService` today parses payload `reminder:<id>` only, so the payload must be generalized (e.g. `practice`) without breaking `launchReminderId()`.

## External / platform integration
- Daily alarm: `flutter_local_notifications` + `timezone`, fixed notification id outside the reminder id range; follow the `flutter-android-reminders` skill (exact alarm, full-screen fallback, reboot rescheduling already handled by the plugin boot receiver).
- Privacy: nothing leaves the phone, no audio stored (CC-06). Sanayin is never locked.

## Decisions
- Controller owns the session state; no new "use-case" layer (CLAUDE.md: add one only when two controllers reuse the logic).
- Question building lives in `services/nlp/` as a pure class because repositories may import pure `nlp/` helpers; the repository calls it during sync, the controller never builds SQL.
- Reuse `PracticeItem.postpone` for "Mamaya na lang" (box unchanged).
