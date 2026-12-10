# Alalay: Comprehensive Application Functional Documentation for QA Test Preparation

| | |
|---|---|
| **Purpose** | Complete functional explanation of every screen, feature, data flow, database table, and external integration for QA test case preparation |
| **Date** | 2026-12-09 |
| **Platform** | Android (minSdk 30, compileSdk 37); Filipino/Tagalog UI & TTS |
| **Architecture** | Strict MVVM + Repository (`Provider` / `ChangeNotifierProvider`), enforced by `test/architecture/mvc_imports_test.dart` |

---

## 1. Application Structure

### 1.1 Entry Point & Initialization (`lib/main.dart`)
1. `WidgetsFlutterBinding.ensureInitialized()`.
2. `AppDatabase.openEncrypted()`: opens `alalay.db` with `sqflite_sqlcipher` using a 256-bit random key stored in Android Keystore (`alalay_db_key_v1`) via `FlutterSecureStorage` (if key is missing and file exists, deletes old DB and generates a new key; `kIsWeb` dev shortcut uses unencrypted `databaseFactoryFfiWeb`).
3. `SettingsRepository(database).load()`: loads singleton `settings` row (`id = 1`), creating defaults on first launch.
4. `FlutterNotificationService().init()`: initializes timezone data (`FlutterTimezone.getLocalTimezone()`), creates Android alarm channels (`paalala_medicine_v1`, `paalala_appointment_v1`), and hooks tap listeners (wrapped in `try/catch` so notification init failure does not block app launch).
5. AI client selection:
   - **Gemini (`GeminiClient`)**: creates `HttpGeminiClient(AppConfig.geminiApiKey)` if `AppConfig.geminiApiKey` (`--dart-define-from-file=secrets.json`) is non-empty and `!kIsWeb`; otherwise `NullAiService` (offline rules only).
   - **Offline LLM (`LocalLlmService`)**: initializes `EdgeAiEngine.init()` and `EdgeAiLocalLlmService` if `AppConfig.localModelUrl` and `AppConfig.localModelSha256` are non-empty; otherwise `NullLocalLlmService`.
6. Launches `AlalayApp(...)` and calls `_routeReminderTaps(notifications)` to handle both cold-start launch notifications and live notification taps via `AppRoutes.navigatorKey`. On fatal startup failure, renders `StartupErrorApp`.

### 1.2 Dependency Injection & State Management (`lib/app.dart`)
`AlalayApp` wraps the app in a `MultiProvider` wired strictly in layer order:
- **Services (`Provider<T>`):** `AppDatabase`, `Clock`, `TextMatcher`, `Synonyms`, `DateParser`, `DocumentRules`, `SafetyRules`, `OfflineIntentParser`, `TtsService`, `SpeechService`, `FeedbackService`, `PermissionService`, `OcrService`, `CameraService`, `LockService`, `CallService`, `NotificationService`, `LocalLlmService`.
- **Repositories (`Provider<T>`):** `AiInteractionRepository`, `MemoryRepository`, `ReminderRepository`, `MedicineRepository`, `PracticeRepository`, `ChatRepository`, `FamilyRepository`, `SettingsRepository`.
- **Controllers (`ChangeNotifierProvider<T>`):** `SettingsController` (`lazy: false`), `ShellController`, `SetupController`, `SetupTaskController`, `HomeController`, `LibraryController`, `ProfileController`, `PaalalaController`, `SanayinController`, `PakingganController`, `LaiController`, `ChatHistoryController`, `BasahinController`, `AssistantBubbleController`.
- **Global UI wrapper:** `MaterialApp` configured with `AppRoutes.navigatorKey`, `AppRoutes.observer` (`TopRouteObserver`), `AlalayTheme` light/dark themes, global `MediaQuery.textScaler` from `SettingsController.textScale`, and the floating `AssistantBubbleController` overlay.

### 1.3 Navigation Structure (`lib/routes/app_routes.dart`)
- **Initial Route:** `AppRoutes.initialRoute(setupDone: settings.setupDone)` → `/setup` if `false`, `/` (`MainShell`) if `true`.
- **MainShell (`/`):** 5-tab interface (`Home`, `Library`, `Lai` center FAB/drawer, `Mga Gamit`/`Features`, `Profile`). Non-Lai tabs stay mounted via `Offstage` + `TickerMode`; `LaiScreen` slides up over a scrim when pulled/opened.
- **Pushed Routes:**
  - `/basahin` (`BasahinScreen`, returns `ScannedDocument?` when opened from Lai's `+` button)
  - `/paalala` (`PaalalaScreen`, optional `int reminderId` argument)
  - `/sanayin` (`SanayinScreen`)
  - `/pakinggan` (`PakingganScreen`)
  - `/pamilya` (`PamilyaScreen`)
  - `/settings` (`SettingsScreen`)
  - `/kasaysayan` (`KasaysayanScreen`)
  - `/memory-edit` (`MemoryEditScreen`, requires `Memory` argument)
  - `/setup-task` (`SetupTaskScreen`, requires `SetupTask` argument)
  - `/lai-history` (`LaiHistoryRoute`, custom circular-reveal panel)
  - `/researcher` (`ComingSoonScreen` stub)

### 1.4 Shared Widgets & Cross-Cutting Mixins
- **`SpokenReplyMixin` (`lib/controllers/spoken_reply_mixin.dart`):** Used by speaking controllers. `say(text, {pattern})` updates `caption`, triggers `FeedbackService` vibration, speaks via `TtsService`, and supports `repeatCaption()` / `repeatSlower()`. `safeNotify()` prevents `notifyListeners()` after disposal.
- **`AssistantBubbleController`:** Listens to speaking controllers and displays a floating caption pill above the navbar or at the bottom of pushed screens. Automatically hides on `LaiScreen`, during `Setup`, when a `PopupRoute` (e.g., `UrgentAlertSheet`) is open, or when `captionInline` is true.
- **Shared Widgets (`lib/views/widgets/`):** `PageHeader`, `CaptionView`, `BigActionButton`, `ConfirmCard`, `PinnedConfirm`, `StackedAnswers`, `LockGate`, `UrgentAlertSheet`, `HighlightedText`, `ListCard`, `ListRow`, `TagPill`, `PillChip`, `PillSegments`, `MicBar`, `OfflineModelRow`, `AlalayIcon`, `AlalayLogo`.

---

## 2. Complete Feature Inventory

| Feature | Purpose | Screen(s) | Controller(s) | Offline? | Status |
|---|---|---|---|---|---|
| **Setup** | First-launch onboarding (language, permissions, text size, voice, speech check, consent) | `SetupScreen` | `SetupController` | Yes (optional model download needs internet) | Built, check pending |
| **Setup Tasks** | Post-setup personal tasks on Home (medicines, family, practice time, phone lock) | `SetupTaskScreen` | `SetupTaskController` | Yes | Built, check pending |
| **MainShell & Floating Bubble** | 5-tab navigation, Lai pull-up drawer, floating caption pill | `MainShell` | `ShellController`, `AssistantBubbleController` | Yes | Built, check pending |
| **Home** | Daily summary: greeting, quick actions, next setup task, next reminder, practice card | `HomeScreen` | `HomeController` | Yes | Built, check pending |
| **Features ("Mga Gamit")** | Launcher tab for Basahin, Paalala, Sanayin, Pakinggan | `FeaturesScreen` | Reads `HomeController` | Yes | Built, check pending |
| **Basahin** | Camera/gallery OCR, scam check, word-highlighted TTS, Q&A, date reminder offer, save | `BasahinScreen` | `BasahinController` | Yes (AI doc Q&A fallback needs internet) | Built, check pending |
| **Lai** | Voice/text assistant for saving, recalling, reminders, safety alerts, everyday Q&A | `LaiScreen` | `LaiController` | Yes (Gemini needs internet; local LLM optional) | Built, check pending |
| **Lai History** | Slide-out panel of past chat sessions (pin, rename, archive, delete) | `LaiHistoryPanel` | `ChatHistoryController` | Yes | Built, check pending |
| **Pakinggan** | Continuous live speech-to-text captioning & saving conversation notes | `PakingganScreen` | `PakingganController` | Yes (uses Android STT) | Built, check pending |
| **Library ("Mga Alaala")** | Categorized memory & medicine schedule viewer, search, filter, lock-protected | `LibraryScreen` | `LibraryController` | Yes | Built, check pending |
| **Memory Edit** | Edit or delete a saved memory with repeat-back confirmation | `MemoryEditScreen` | `LibraryController` | Yes | Built, check pending |
| **Paalala** | Reminder list (Today/Medicines/Dates) & full-screen alarm response UI | `PaalalaScreen` | `PaalalaController` | Yes | Built, check pending |
| **Kasaysayan** | Past reminder history (with empty Alerts & Scans tabs) | `KasaysayanScreen` | `PaalalaController` | Yes | Built, check pending |
| **Sanayin** | Spaced-repetition (Leitner 5-box) memory recall practice with hints | `SanayinScreen` | `SanayinController` | Yes | Built, check pending |
| **Profile & Settings** | Comfort settings, AI/auto-save toggles, offline model, family phone, "Burahin lahat" | `ProfileScreen`, `SettingsScreen` | `ProfileController`, `SettingsController` | Yes (model download needs internet) | Built, check pending |
| **Pamilya** | View family contact & toggle urgent alert (pairing server stubbed) | `PamilyaScreen` | `ProfileController` | Yes | Built, check pending |
| **Researcher** | Hidden 7-tap entry on version label | `ComingSoonScreen` | `ProfileController` | Yes | Sprint 2 stub |

---

## 3. User Navigation & Application Flow

1. **First Launch (`setupDone == false`):** App opens `/setup` with no back stack underneath. Completing Consent & Done marks `setupDone = true` and replaces stack with `/` (`MainShell`).
2. **Normal Tab Flow (`MainShell`):**
   - Tapping tabs switches between `Home`, `Library`, `Features`, and `Profile`.
   - Tapping/long-pressing/dragging up the center `Lai` FAB opens `LaiScreen` (with `LaiController.resumeChat()`, starting a fresh session if idle `>= 30 min`).
   - Switching away from `Library` or backgrounding the app (`AppLifecycleState.paused`) automatically calls `LibraryController.relock()`.
3. **Notification Tap Flow (Cold Start or Background):**
   - Reminder notification tap (`reminder:<id>`) pushes `/paalala` with `arguments: id` via `AppRoutes.navigatorKey`.
   - Practice notification tap (`practice`) pushes `/sanayin`.
4. **Shared-Phone Lock Flow (`needsLock == true`):**
   - `LibraryScreen`, `MemoryEditScreen`, `PamilyaScreen`, and the family-phone/"Burahin lahat" section of `SettingsScreen` display `LockGate` (4-digit PIN + optional biometric).
   - `Home`, `Lai`, `Features`, `Basahin`, `Pakinggan`, `Sanayin`, and `Paalala` are **never** locked.
5. **Reset Flow ("Burahin lahat"):**
   - Requires unlock (if locked) + two `"Oo"` confirmations in `SettingsScreen` → wipes all DB tables + `VACUUM`, cancels all OS notifications, clears PIN & lockout keys, resets controllers, and replaces navigation stack with `/setup`.

---

## 4. Detailed Explanation of Every Screen and Feature

### 4.1 Setup (`SetupScreen` / `SetupController`)
1. **Identification:** First-time onboarding wizard (`SU-01`–`SU-08`, `CC-06`).
2. **Screen Layout:** `PageHeader` (back button after step 0, 5-step progress dashes on numbered steps), `CaptionView`, step body (`_LanguageStep`, `_PermissionsStep`, `_ReadingStep`, `_ListeningStep`, `_DownloadsStep`, `_ConsentStep`, `_DoneStep`), and `_BottomBar` primary CTA.
3. **Functionality:**
   - *Language:* `PillSegments` (Filipino / English).
   - *Permissions:* Sequentially requests `microphone`, `notifications`, `exactAlarms`, `batteryExemption` (all 4 required to proceed) plus optional `camera`, `fullScreenAlerts`. Opens Android App Settings if blocked (`PermissionState.blocked`). Refreshes on `AppLifecycleState.resumed`.
   - *Reading:* `OptionTile`s for `AppSettings.textPresets` (previewed without global scaling).
   - *Listening:* Sample play button, volume slider (`0.0–1.0`), rate & pitch `PillSegments`.
   - *Downloads:* Checks Filipino TTS voice & STT recognizer, tests on-device speech (`testSpeech()`), and optionally downloads offline LLM (`OfflineModelRow`).
   - *Consent:* Non-blocking comprehension quiz (`PillChip`s), expandable full consent text, and required `CheckboxListTile`.
   - *Done:* Summary + `finish()` button.
4. **Data Flow:** User input → `SetupController` → `PermissionService` / `TtsService` / `SpeechService` / `SettingsController` → `SettingsRepository` → `settings` table → navigate to `/`.
5. **Business Logic:** `canProceed` blocks `permissions` until all 4 required permissions are granted, and blocks `consent` until `_consentAccepted` is true.
6. **States:** 7 `SetupStep` values; `isPending` spinner per permission; `needsFix` error state; `_finishing` guard against double-tap.
7. **Error Handling:** Denied/blocked permissions speak `permissionDenied` / `permissionBlocked` and offer Settings link; missing offline speech pack sets `offlinePack: false` and speaks `speechPackMissing`; DB save failure speaks `settingNotSaved`.
8. **Security & Permissions:** Requests OS permissions with spoken Filipino explanations before system prompts. Records `consentDate` and `consentVersion`.
9. **Dependencies:** `SettingsController`, `PermissionService`, `TtsService`, `SpeechService`, `FeedbackService`, `Clock`, `LocalLlmService`.
10. **QA Considerations:** Back navigation on step 0 vs steps 1–6; permanently denied permission recovery; returning from Android Settings; double-tap on `finish()`; text scale `2.2×` without overflow.

---

### 4.2 Setup Tasks (`SetupTaskScreen` / `SetupTaskController`)
1. **Identification:** Post-setup personal configuration cards shown on Home (`medicines`, `family`, `practice`, `phoneLock`).
2. **Screen Layout:** `PageHeader`, `CaptionView`, task-specific body (`MedicinesTaskBody`, `FamilyTaskBody`, `PracticeTaskBody`, `PhoneLockTaskBody`), and pinned `"Tapos na"` button.
3. **Functionality:**
   - `medicines`: Add medicine names, times, and duration (`1–365` days or ongoing) with `"Wala akong gamot"` option.
   - `family`: Enter family member name, phone, and `namesToMask`.
   - `practice`: Choose daily Sanayin time.
   - `phoneLock`: Toggle `sharedPhone`, choose PIN (`4` digits, entered twice) or fingerprint.
   - `"Mamaya na"` on Home defers the current card for the current session only (`_later`).
4. **Data Flow:** User → `SetupTaskController` → `MedicineRepository` / `FamilyRepository` / `LockService` / `SettingsController` → SQLite & Keystore → pops `true` to Home → Home triggers `PaalalaController.sync()` & `SanayinController.sync()`.
5. **Business Logic:** Medicine names reject `dosePattern`; days validated `1..365`; PIN must match `^\d{4}$` and match confirmation draft; `PopScope` discards unsaved task state if user presses Back without `Tapos na`.
6. **States:** `loading`, `active`, `canFinish`, `_later` set.
7. **Error Handling:** Validation errors (`dosePattern`, invalid phone, mismatched PIN) speak `ReplyTemplates` errors and keep user on screen.
8. **Security & Permissions:** Sets PBKDF2-hashed PIN in `LockService` (`FlutterSecureStorage`) when `phoneLock` is enabled.
9. **Dependencies:** `SettingsController`, `MedicineRepository`, `FamilyRepository`, `LockService`, `Clock`.
10. **QA Considerations:** Back button discards changes; `dosePattern` rejection on medicine names; PIN mismatch vs valid 4-digit PIN; `"Mamaya na"` resets on app restart or `"Burahin lahat"`.

---

### 4.3 Home (`HomeScreen` / `HomeController`)
1. **Identification:** Primary landing tab (`HO-01`, `HO-02`).
2. **Screen Layout:** `HomeHeader` (time-of-day greeting + `seniorName`), two `HomeActionCard`s (`"Ano ito?"` → `/basahin`, `"Magsalita"` → `AppTab.lai`), conditional `SetupTaskCard`, next reminder `ListCard`, and today's practice `ListCard` (`"Simulan"` → `/sanayin`).
3. **Functionality:** Read-only dashboard; refreshes on tab enter and after returning from Basahin/Sanayin/SetupTask.
4. **Data Flow:** `HomeController.load()` → `ReminderRepository` + `MedicineRepository` + `PracticeRepository` → UI update (no TTS/vibration).
5. **Business Logic:** Morning `<12`, afternoon `<18`, evening `>=18`; `practiceMinutes` estimated from due item count (capped at 3 daily items).
6. **States:** Empty reminders/practice vs populated upcoming items; responsive 2-column vs stacked action cards.
7. **Error Handling:** Note: `CLAUDE.md` notes `HomeController` does not wrap repository calls in `try/catch`.
8. **Security & Permissions:** Never locked (must always remain accessible for seniors).
9. **Dependencies:** `ReminderRepository`, `MedicineRepository`, `PracticeRepository`, `Clock`, `SetupTaskController`, `ShellController`.
10. **QA Considerations:** Greeting transitions at 12:00 and 18:00; layout at `360×740` and `2.2×` text scale; refreshing counts after completing a reminder or Sanayin session.

---

### 4.4 Features Tab (`FeaturesScreen`)
1. **Identification:** Launcher tab (`"Mga Gamit"`) listing core tools.
2. **Screen Layout:** `PageHeader`, 4 `FeatureRow`s (`Basahin`, `Paalala`, `Sanayin`, `Pakinggan`), footer note.
3. **Functionality:** Each row pushes its named route and calls `HomeController.load()` on return. Displays live counts (`remindersLeftToday`, `nextPracticeAt`).
4. **Data Flow:** UI → `Navigator.pushNamed` → target screen → return → `HomeController.load()`.
5. **Business Logic / States / Errors / Security:** Pure navigation launcher; never locked.
6. **QA Considerations:** Live badge counts update after creating/answering reminders or completing Sanayin.

---

### 4.5 Basahin (`BasahinScreen` / `BasahinController`)
1. **Identification:** Document/medicine-label reader, scam checker, and document Q&A (`BA-01`–`BA-11`).
2. **Screen Layout:**
   - `aiming`: Dark camera preview with yellow corner brackets, torch toggle, gallery button, yellow shutter button, dark `CaptionView`.
   - `recognizing`: Dark spinner with `"Binabasa po…"` and `"Offline"` pill.
   - `showing`: Light `PageHeader`, optional `PinnedConfirm`, optional red `_ScamWarningCard`, `A−`/`A+` text controls, `HighlightedText`, `_ReadControls` (`Ulitin`, `Mas mabagal`, `Tigil`), optional `dateOffer` `ListCard`, typed question `TextField`, and `_ShowingFooter` (`Magtanong`, `I-save ito` / `Mali`).
   - Modals: `UrgentAlertSheet`, `_DateSheet`.
3. **Functionality:** Live camera guidance (`onFrame` every 500ms) → capture or gallery pick → ML Kit OCR → temp image deleted → `ScamDetector.check` → `readAloud()` (word-by-word TTS highlighting) → Q&A (voice/typed) → optional save to `memories` (`document`) → optional reminder creation from detected dates.
4. **Data Flow:** Camera/Gallery → `OcrService.readFile` (deletes file in `finally`) → `ScamDetector` & `DocumentRules` → `BasahinController` → `DocumentAnswerer` (`SafetyRules` → `DocumentRules` → `AiService.answerDocumentQuestion`) → `MemoryRepository` / `ReminderRepository` + `PaalalaController.sync()`.
5. **Business Logic:**
   - `GuidanceRules`: `brightness < 60` auto-enables torch; `lineCount == 0` → `noText`; `medianLineHeight < 0.022` → `tooFar`.
   - `ScamDetector`: flags OTP/PIN requests, suspicious links, prize claims; blocks auto-reading until user chooses `"Basahin pa rin"`.
   - Medicine labels (2+ medicine keywords): prepends `labelIntro` and appends doctor/pharmacist referral (`labelReferral`).
   - Online document Q&A requires `quotesDocument()` (>=70% ordered word match in 1–2 OCR lines).
   - `acceptDateOffer()` creates evening-before + morning-of reminders (`dosePatternSafe` title).
6. **States:** `aiming`, `recognizing`, `showing`; `listening`, `reading`, `isScamFlagged`, `urgent`, `pendingSave`, `lastSaved`.
7. **Error Handling:** Camera/OCR failure speaks `ocrFailed`/`noTextFound`; mic denied speaks `permissionDenied`; past reminder date speaks `reminderPast`; offline/AI failure falls back to `DocumentRules` or `askNotFoundOffline`.
8. **Security & Permissions:** `CAMERA` and `RECORD_AUDIO` permissions; temp images deleted in `finally` even on error; `captionLogged = false` (document text never saved to chat logs); `NameMask` masks PII before Gemini.
9. **Dependencies:** `CameraService`, `OcrService`, `DocumentRules`, `ScamDetector`, `SafetyRules`, `AiService`, `MemoryRepository`, `ReminderRepository`, `PaalalaController`, `FamilyRepository`, `CallService`.
10. **QA Considerations:** Temp file deletion verified on both success and OCR failure; scam warning blocks auto-read; `UrgentAlertSheet` on urgent Q&A; `autoSave` on vs off (`ConfirmCard`); `forLai` handoff returns `ScannedDocument` to Lai.

---

### 4.6 Lai & Lai History (`LaiScreen` / `LaiController` / `LaiHistoryPanel` / `ChatHistoryController`)
1. **Identification:** Voice-first conversational assistant (`CH-01`–`CH-13`, `CC-03`–`CC-05`) and session history drawer.
2. **Screen Layout:**
   - `LaiScreen`: `PageHeader` (online/offline status + history `☰` button), empty-state suggestions or reversed chat `ListView` (`DatePill`, `UserBubble`, `LaiBubble`, `SavedCard` + `"Mali"`, `NoteBox` for `guard`, `StackedAnswers` for `Oo`/`Hindi`), and `_InputRow` (`+` attach photo, `TextField`, send).
   - `LaiHistoryPanel`: Circular-reveal drawer with `"Bagong usapan"`, Pinned, Recent, and collapsible Archived sections, row `⋯` menu (`Pin`, `Rename`, `Archive`, `Delete` with `ConfirmCard`).
3. **Functionality & Data Flow:**
   - Turn pipeline: Pending `Oo`/`Hindi` check → `SafetyRules.check` (offline, urgent > medical) → `LocalQuestions.match` → `AiService.extractIntent` (if `onlineAi` & reachable, with up to 6 masked context turns) → `OfflineIntentParser.parse` fallback → intent dispatch (`save*`, `logMedicine`, `recall`, `setReminder`, `edit`, `delete`, `everydayQuestion`, `openScreen`, `unknown`).
   - `everydayQuestion` / `unknown` fallback chain: Gemini `phraseEverydayReply` → `LocalLlmService.reply` (`fallback: true`, `"Offline na sagot"`) → failure message with retry button.
4. **Business Logic:**
   - Write intents (`save*`, `setReminder`, `edit`, `delete`, `logMedicine`) hold `_pending` and require `"Oo"` confirmation before DB write.
   - `logMedicine` confirmation also calls `PaalalaController.confirmNearestMedicine()`.
   - Sessions auto-reset after `30 min` idle (`AppConfig.sessionIdle`), max `100` messages per session (`chatHistoryLimit`), max `30` unpinned sessions (`sessionKeep`).
5. **States:** `_busy`, `_listening`, `_thinking`, `_pending`, `_urgent`, `_online`, `_turnFallback`, `_doc`.
6. **Error Handling:** Network/timeout/daily-cap (`60/day`) falls back seamlessly to offline rules or local LLM; failed everyday messages show retry option; DB write errors logged via `AppLogger` and answered with `ReplyTemplates.laiError`.
7. **Security & Permissions:** `RECORD_AUDIO`; `SafetyRules` runs offline before AI; `NameMask` masks names, emails, and phone numbers before Gemini; doses blocked by `dosePattern` and `AiJsonValidator`; `UrgentAlertSheet` uses `tel:` dialer only.
8. **Dependencies:** `SafetyRules`, `OfflineIntentParser`, `LocalQuestions`, `AiService`, `LocalLlmService`, `DocumentRules`, `ScamDetector`, `MemoryRepository`, `ReminderRepository`, `ChatRepository`, `PaalalaController`, `FamilyRepository`, `CallService`.
9. **QA Considerations:** Urgent & medical refusal on 100% of guarded phrases (even offline); near-misses (`"Nakainom na ako"`) not blocked; `"Oo"` vs `"Hindi"` on saves/reminders/deletes; `"Mali"` undo; 30-min session timeout; attached photo Q&A.

---

### 4.7 Pakinggan (`PakingganScreen` / `PakingganController`)
1. **Identification:** Live continuous speech-to-text captioning & conversation note saver (`CH-13`).
2. **Screen Layout:** `PageHeader` (listening indicator), error banner, scrollable transcript box, `BigActionButton` (Start/Resume/Pause), and `"I-save ito"` / `"Burahin"` buttons when transcript is non-empty.
3. **Functionality & Data Flow:** Loops `SpeechService.listenOnce(localeId: 'fil-PH')` appending segments until paused/disposed. `"I-save ito"` derives a topic label (`deriveTopicLabel`, stripping 29 filler words) and saves `MemoryCategory.conversationNote` via `MemoryRepository.save`.
4. **Business Logic & Error Handling:** Stops loop on `languageUnavailable` or `not_available`. Rejects transcripts containing `dosePattern` (`ValidationException`) with `pakingganDoseBlocked` error.
5. **Security & Permissions:** `RECORD_AUDIO`; no audio files are ever persisted (`CLAUDE.md` privacy rule 3).
6. **QA Considerations:** Continuous multi-segment capture; pause/resume; leaving screen pauses mic; dose-containing transcript rejection; clear button.

---

### 4.8 Library & Memory Edit (`LibraryScreen` / `MemoryEditScreen` / `LibraryController`)
1. **Identification:** Memory & medicine schedule browser (`MA-01`, `MA-02`) and full-page editor.
2. **Screen Layout:**
   - `LibraryScreen`: `PageHeader` (with search field + voice search mic + manual lock button when unlocked), category `PillChip` filter bar, day-grouped `ListRow`s, and active medicine schedules. Shows `LockGate` when locked.
   - `MemoryEditScreen`: `PageHeader`, item/detail `TextField`s, category `PillChip`s (locked for `document`), `ConfirmCard` on save/delete. Shows `LockGate` when locked.
3. **Functionality & Data Flow:** Search/filter operates on loaded `_groups`; edits/deletes set `_pending` (`PendingChange`) and require `"Oo"` confirmation before `MemoryRepository.update`/`delete` (which also retires linked `practice_items`).
4. **Security & Permissions:** Gated by `LockGate` when `needsLock` is true; `load()`, `requestEdit()`, `requestDelete()`, and `confirm()` are all blocked while `locked`; auto-relocks on tab switch away from `Library` or `AppLifecycleState.paused`.
5. **QA Considerations:** PIN & fingerprint unlock; failed-attempt lockout; auto-relock on background/tab switch; direct `/memory-edit` lock guard; `"Oo"` vs `"Hindi"` on edit/delete; empty field validation.

---

### 4.9 Paalala & Kasaysayan (`PaalalaScreen` / `KasaysayanScreen` / `PaalalaController`)
1. **Identification:** Medicine, appointment, bill, and home-check reminders (`PA-01`–`PA-09`) and reminder history.
2. **Screen Layout:**
   - `PaalalaScreen` (list mode): `PageHeader`, `PillSegments` (`Today`, `Medicines`, `Dates`), `"Kasaysayan"` link.
   - `PaalalaScreen` (alert mode, opened with `reminderId`): Dark scaffold with animated yellow `_Frame`, `CaptionView`, `"Oo"` / `"Hindi pa"` / `"Mamaya na"` buttons, and voice answer mic.
   - `KasaysayanScreen`: `PageHeader`, 3 tabs (`Paalala` history, `Babala` empty, `Na-scan` empty).
3. **Functionality & Data Flow:** `sync()` reconciles missed reminders, tops up daily medicine reminders for a 7-day window, schedules OS exact alarms (attempts `0..3` at `10 min` intervals), and cancels stale OS alarms. Answering records `ReminderResponse` (and logs `medicineLog` memory on confirmed medicine).
4. **Business Logic:** `maxRepeats = 3`, `repeatInterval = 10 min`. Snoozing past 3 attempts marks `missed`. `exactAlarmDenied` spoken once if `canScheduleExact()` is false.
5. **Security & Permissions:** `POST_NOTIFICATIONS`, `SCHEDULE_EXACT_ALARM`, `USE_FULL_SCREEN_INTENT`, `RECEIVE_BOOT_COMPLETED`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. **Never locked** (safety rule).
6. **QA Considerations:** Cold-start & warm-start notification tap routing; snooze 3× → missed; medicine confirmation creates `medicineLog` memory; `Kasaysayan` tabs; exact alarm denied fallback.

---

### 4.10 Sanayin (`SanayinScreen` / `SanayinController`)
1. **Identification:** Daily spaced-repetition recall practice (`SA-01`–`SA-09`).
2. **Screen Layout:** `PageHeader`, `invited` view (due items preview + `"Simulan"` / `"Mamaya na lang"`), `asking`/`listening` view (`LaiAvatar`, `CaptionView`, mic button, text field, `"Hindi ko maalala"`, `"Ipakita ang sagot"`), `done` view (encouraging feedback with no numeric score + next practice time).
3. **Functionality & Data Flow:** `sync()` schedules daily practice alarm. `start()` syncs `memories` → `practice_items` via `PracticeQuestionBuilder` (`itemLocation < 3 days`, `conversationNote < 7 days`, `personalInfo`, future `eventDate`) and loads up to `3` due items (`dueItems`). `answer()` evaluates with `TextMatcher.answerMatches` (Levenshtein + phonetic normalization, `minRecall = 0.5`).
4. **Business Logic:** 5-box Leitner spacing; wrong/forgot answers offer up to `2` hints (`maxHints = 2`) and queue the item for end-of-session retest (`_retest`). `"Mamaya na lang"` postpones queued items by `2 hours` and schedules `practiceLaterId`.
5. **Security & Permissions:** `RECORD_AUDIO`; no AI calls (fixed templates only); skips memories containing `dosePattern`.
6. **QA Considerations:** Leitner box promotion/demotion; up to 2 hints; retest queue; 2-hour postpone; phonetic/fuzzy Tagalog matching; daily alarm rescheduling when `practiceTime` changes in Settings.

---

### 4.11 Profile, Settings, Pamilya, & ComingSoon
1. **Identification:** User preferences (`SE-01`, `SE-02`), family contact/urgent alert, data wipe, and Sprint 2 Researcher stub.
2. **Screen Layout:**
   - `ProfileScreen`: User header, `Pamilya` card, 5 settings summary rows, `"Lahat ng setting"` link.
   - `SettingsScreen`: Comfort presets (text size with 2.0× confirmation, voice rate/pitch, theme), switches (vibration, auto-save, online AI), `OfflineModelRow`, practice time picker, **lock-gated** family phone + privacy consent + `"Burahin lahat"` (`ConfirmCard`), and 7-tap version label.
   - `PamilyaScreen`: **Lock-gated** screen showing `pamilyaPairingSoon` notice, family phone, and urgent alert switch.
   - `ComingSoonScreen`: Placeholder for `/researcher`.
3. **Security & Permissions:**
   - `PamilyaScreen` and the family-phone / `"Burahin lahat"` section of `SettingsScreen` are gated by `LockGate` when `needsLock` is true, and `ProfileController` blocks `saveFamilyPhone`, `setUrgentAlert`, `startErase`, and `confirmErase` while `locked`.
   - `LockService` stores PINs as PBKDF2-HMAC-SHA256 salted hashes (`v2:<salt>:<hash>`) in Android Keystore and enforces a 5-failure / 30s progressive lockout.
   - `"Burahin lahat"` requires 2 `"Oo"` confirmations, runs `AppDatabase.wipeAll()` (`DELETE` + `VACUUM`), cancels all notifications, clears PIN/lockout keys, and resets to `/setup`.
4. **QA Considerations:** Lock enforcement on `PamilyaScreen` & `SettingsScreen`; 5 wrong PINs → 30s cooldown persisting across restart; 2-step `"Burahin lahat"` cancellation vs completion; 2.0× emergency text size confirmation; 7 taps → `/researcher`.

---

## 5. Database and Data Flow Investigation

### 5.1 Database Engine & Encryption (`AppDatabase`, `Schema` v11)
- **Engine:** `sqflite_sqlcipher` (`alalay.db`), `PRAGMA foreign_keys = ON`.
- **Key Management (`DatabaseKeyStore`):** 32 random bytes (`Random.secure()`) stored as hex in Android Keystore via `FlutterSecureStorage` under `alalay_db_key_v1`.
- **Backup Exclusion:** `AndroidManifest.xml` (`allowBackup="false"`, `fullBackupContent="false"`) and `data_extraction_rules.xml` exclude all backup and device-transfer domains.
- **Wipe:** `wipeAll()` deletes every row in `Schema.allTables` (children-first order) in a transaction, then executes `VACUUM` outside the transaction.

### 5.2 Tables, Relationships, & Retention (`lib/services/database/schema.dart`)

| Table | Purpose | Key Columns & Relationships | Retention / Limits |
|---|---|---|---|
| `settings` | Singleton (`id = 1`) app preferences, lock config, consent | `language`, `text_size`, `speech_rate`, `pitch`, `volume`, `vibration_enabled`, `practice_time`, `auto_save`, `online_ai`, `names_to_mask`, `senior_name`, `theme_mode`, `shared_phone`, `lock`, `setup_done`, `setup_tasks_done`, `test_mode` | Singleton row |
| `family_link` | Singleton (`id = 1`) family contact & urgent alert switch | `member_name`, `pairing_id`, `family_phone`, `urgent_alert`, `family_may_add_medicine` | Singleton row |
| `family_messages` | Stubbed family message log | `type`, `sent_at`, `seen_at`, `body` | 30-day expiry (`deleteExpired`) |
| `memories` | Saved senior memories & document summaries | `category` (6 types), `item`, `item_normalized`, `place`, `content`, `event_date`, `created_at`, `source`, `active` | Indexed `(category, item_normalized, created_at)`; fuzzy scan limit 500 |
| `medicines` | Active & deactivated medicine schedules (no dose column) | `name`, `times`, `start_date`, `end_date`, `added_by`, `accepted`, `active` | Soft-deactivated (`active = 0`) |
| `reminders` | Scheduled reminders & statuses | `type`, `title`, `due_at`, `repeat_rule`, `status`, `linked_memory_id` (FK `memories` `ON DELETE SET NULL`), `linked_medicine_id` (FK `medicines` `ON DELETE SET NULL`), `notification_id`, `attempts` | Indexed `(status, due_at)`; 7-day top-up window |
| `reminder_responses` | Audit log of senior's reminder answers | `reminder_id` (FK `reminders` `ON DELETE CASCADE`), `answer`, `answered_at` | Cascades on reminder delete |
| `practice_items` | Spaced-repetition cards for Sanayin | `source`, `source_id`, `question`, `answer_keywords`, `box` (`1..5`), `next_due`, `retired` | Retired when source edited/deleted |
| `practice_logs` | Sanayin answer history | `practice_item_id` (FK `practice_items` `ON DELETE CASCADE`), `asked_at`, `box`, `result` | Cascades on item delete |
| `chat_sessions` | Lai conversation sessions | `kind`, `title`, `started_at`, `last_at`, `pinned`, `archived` | Keeps newest 30 unpinned sessions (`_pruneSessions`) |
| `chat_messages` | Messages & Abiso notices within sessions | `kind`, `text` (doses blanked), `at`, `saved_category`, `fallback`, `failed`, `session_id`, `notice` | Keeps newest 100 messages per session |
| `ai_interactions` | AI/rules telemetry | `created_at`, `task`, `path`, `intent`, `latency_ms`, `success`, `prompt_version`, `test_input`, `test_output` | `test_input`/`test_output` logged only when `test_mode == 1` |

### 5.3 Validation & Transaction Rules
- Every repository calls `model.validate()` before `insert`/`update` (enforcing `dosePattern` rejection on medicines, memories, and reminders, and non-past checks on new reminders).
- Multi-table mutations (`MedicineRepository.add`/`replaceSeniorSchedules`/`remove`, `MemoryRepository.update`/`replace`/`delete`, `ReminderRepository.recordAnswer`, `PracticeRepository.recordAnswer`, `ChatRepository.insert`/`deleteSession`/`_pruneSessions`) run inside SQLite `db.transaction(...)`.

---

## 6. AI, API, and External Integration Investigation

| Integration | Implementation | Entry Point | Input / Output & Validation | Offline / Error Behavior |
|---|---|---|---|---|
| **Gemini REST API** | `HttpGeminiClient` (`dart:io` `HttpClient`) + `GeminiAiService` | `LaiController`, `BasahinController` | HTTPS POST to `generativelanguage.googleapis.com` (`gemini-3.1-flash-lite`) with `x-goog-api-key` header. `NameMask` masks names, emails, & phones before send and unmasks on return. `Prompts.documentUserTurn` wraps OCR text in `<<<DOCUMENT>>>` markers. `AiJsonValidator` enforces JSON schema, enums, `dosePattern`, & 3-sentence/`po` rules. | `onlineAi` toggle, `reachable()` (2s DNS), `aiTimeout` (8s), `dailyAiRequestCap` (60/day). Returns `null` on failure → controllers fall back to offline rules / local LLM. |
| **On-Device Local LLM** | `EdgeAiEngine` (`flutter_edge_ai` + `flutter_edge_ai_litertlm`) + `EdgeAiLocalLlmService` | `LaiController` (fallback), `SettingsController` (download/remove) | Downloads `.litertlm` model over `https://` only, checks `expectedBytes` (`AppConfig.localModelBytes`) and `sha256Hex` (deletes on mismatch). `AiJsonValidator.reply` filters output (`po`, `<= 3` sentences, no dose). | `localAiTimeout` (45s). Returns `null` if not installed/disabled/failed → Lai shows offline/retry message. |
| **ML Kit OCR** | `OcrService` (`google_mlkit_text_recognition`) | `BasahinController` | Processes local image path (`TextRecognitionScript.latin`) or live preview `InputImage`; deletes file in `finally`. | 100% on-device. Throws → `BasahinController` speaks `ocrFailed`. |
| **Speech-to-Text** | `SpeechToTextService` (`speech_to_text`) | `LaiController`, `BasahinController`, `PakingganController`, `LibraryController`, `PaalalaController`, `SanayinController`, `SetupController` | Streams audio to platform recognizer (`fil-PH` / `en-PH`); no audio files saved. | Returns `SpeechResult(text, errorCode, languageUnavailable)` on error/timeout. |
| **Text-to-Speech** | `FlutterTtsService` (`flutter_tts`) | `SpokenReplyMixin.say()` | Speaks `ReplyTemplates` strings with configured rate, pitch, volume, and language; emits word progress for `HighlightedText`. | Caught errors logged via `AppLogger`; captions still display on screen. |
| **Local Notifications** | `FlutterNotificationService` (`flutter_local_notifications` + `timezone`) | `main.dart`, `PaalalaController`, `SanayinController`, `ProfileController` | Schedules exact/inexact alarms on Android channels with `fullScreenIntent: true` and `BOOT_COMPLETED` receiver. | Falls back to inexact alarms if exact permission denied (and notifies user once). |
| **Biometrics & PIN** | `LockService` (`local_auth` + `flutter_secure_storage`) | `LibraryController`, `ProfileController`, `SetupController`, `SetupTaskController` | `biometricOnly: true` prompt; PBKDF2-HMAC-SHA256 salted PIN hash + 5-attempt/30s lockout in Keystore. | Returns `false` on platform error; falls back to PIN keypad. |
| **Phone Dialer** | `CallService` (`url_launcher`) | `UrgentAlertSheet` (`LaiController`, `BasahinController`) | Sanitizes number (`[^\d+]`) and launches `tel:` URI (`911` or `familyPhone`). Never auto-dials (`CALL_PHONE` not held). | Returns `false` and logs sanitized warning if dialer unavailable. |
