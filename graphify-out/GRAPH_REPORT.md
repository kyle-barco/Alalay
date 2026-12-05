# Graph Report - Alalay  (2026-12-05)

## Corpus Check
- 244 files · ~131,795 words
- Verdict: corpus is large enough that graph structure adds value.

## Summary
- 3929 nodes · 5839 edges · 144 communities (131 shown, 13 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 42 edges (avg confidence: 0.86)
- Token cost: 259,915 input · 0 output

## Graph Freshness
- Built from commit: `2a0051d2`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- UI Strings (StringsFil)
- Spoken Reply Templates
- Theme Design Tokens
- Setup Controller
- Test Fakes
- Basahin Controller
- Lai Controller
- Setup Step Widgets
- App Settings Model
- Visual Render Tests
- medicine_repository.dart
- DI Root (app.dart)
- Sanayin daily recall practice
- Planning System & Brand Docs
- main_shell.dart
- prompts.dart
- Model & Repository Tests
- Library Controller
- caption_view.dart
- Paalala Controller Logic
- Motion Widgets
- Basahin Screen
- Profile Controller
- Screen Widget Tests
- AI Layer Architecture Docs
- Paalala & History Screens
- Sanayin Controller
- Custom Painters
- Logo & Camera Guidance
- Speech Service
- Settings Controller
- Date Parser
- Gemini AI Service
- Reminder Model
- Medicine Model
- Controller Tests (TTS)
- Library & Memory Edit Screens
- camera_guidance.dart
- Lai & NLP Tests
- NLP Unit Tests
- Schema & Profile Tests
- App Routes
- pakinggan_controller_test.dart
- Practice Item Model
- Cards & Icons
- practice_question_builder.dart
- Document Rules
- render_test.dart
- Notification Service
- Lai Screen
- main_shell.dart
- Sanayin Screen
- Test Pump Helper
- TTS Service
- Parsed Intent Model
- Reminder Repository
- Camera Service
- Home Controller
- Pakinggan Controller
- name_mask.dart
- Family Link Model
- Memory Repository
- DB Schema
- Urgent Alert & Header
- Gemini HTTP Client
- Memory Model
- Pakinggan Screen
- Lai Message Model
- chat_repository_test.dart
- Local LLM Tests
- Brand Icon Tests
- settings_screen.dart
- Encrypted App Database
- Local LLM Service
- Spoken Reply Mixin
- Chat Bubbles
- AI Interaction Model
- Practice Repository
- Text Matcher
- ../../utils/logger.dart
- App Config
- Family Message Model
- Gemini Service Tests
- Edge AI Engine
- Lock Service
- Lock Gate UI
- paalala_controller_test.dart
- 2026-12-05 · Gemini adapter owns name masking, the online switch and the quote check
- Gemini Client Tests
- Practice Log Model
- Detected Date Model
- Scanned Document Model
- setup_screen.dart
- List Row & Tag Pill
- OCR Service
- Reminder Response Model
- PaalalaController
- Reminder Rows
- Validation & DbCodec
- Safety Rules
- Scam Detector
- State
- Architecture Tests
- Document Answer Model
- Permission Service
- Lai Online Fix Plans
- Shell Controller
- alalay_icons.dart
- Pill Segments
- Lai & Pakinggan Requirements
- motion_test.dart
- Null Local LLM
- lock_service_test.dart
- Local Questions
- offline_intent_parser.dart
- Clock
- home_controller_test.dart
- ../models/memory.dart
- gemini_service.dart
- Lai Acceptance Criteria
- VoidCallback
- AlalayColors Extension
- App Permission Model
- UI redesign v2 AI handoff
- AI Code Review Plan
- list_card.dart
- Paalala AI Handoff
- family_repository.dart
- Colors Context Extension
- CustomPainter
- Web Notification Fix
- Per-Turn Online Decision
- ScamDetector / ScamCheckResult / ScamIndicator
- Reboot Rescheduling
- ai_interaction_repository.dart
- Date Reminder Settings
- Subukan Ulit Retry
- Lai Architecture Doc
- Sanayin AI handoff
- ../../utils/logger.dart
- NotificationService
- PLAN README: feature planning for Alalay
- Pakinggan PRD
- notificationTapBackground

## God Nodes (most connected - your core abstractions)
1. `AppDatabase` - 36 edges
2. `AlalayApp` - 31 edges
3. `SetupController` - 30 edges
4. `build` - 29 edges
5. `SettingsController` - 29 edges
6. `PaalalaController` - 21 edges
7. `PLAN README: feature planning for Alalay` - 20 edges
8. `Clock` - 17 edges
9. `HomeController` - 17 edges
10. `ProfileController` - 17 edges

## Surprising Connections (you probably didn't know these)
- `main` --references--> `SettingsController`  [EXTRACTED]
  test/app_test.dart → lib/controllers/settings_controller.dart
- `FakeOcr` --inherits--> `OcrService`  [EXTRACTED]
  test/helpers/fakes.dart → lib/services/ocr_service.dart
- `FakeCamera` --inherits--> `CameraService`  [EXTRACTED]
  test/helpers/fakes.dart → lib/services/camera_service.dart
- `FakeLock` --inherits--> `LockService`  [EXTRACTED]
  test/helpers/fakes.dart → lib/services/privacy/lock_service.dart
- `FakeCalls` --inherits--> `CallService`  [EXTRACTED]
  test/helpers/fakes.dart → lib/services/call_service.dart

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Lai reply pipeline: safety, local questions, Gemini, on-device model** — plan_lai_architecture_safetyrules, plan_lai_ai_handoff_localquestions, plan_lai_architecture_aiservice, plan_offline_lai_architecture_localllmservice, plan_lai_architecture_laicontroller [EXTRACTED 1.00]
- **Paalala alert to answer flow** — plan_paalala_architecture_notificationservice, plan_paalala_architecture_paalalascreen, plan_paalala_architecture_paalalacontroller, plan_paalala_architecture_recordanswer [EXTRACTED 1.00]
- **Brand-dark theming system** — plan_brand_dark_architecture_alalaycolors, plan_brand_dark_architecture_alalaytheme, plan_brand_dark_architecture_lightsurface, plan_brand_dark_data_model_settings_theme_mode [EXTRACTED 1.00]
- **Per-feature document templates (one question each)** — plan__templates_prd, plan__templates_acceptance_criteria, plan__templates_implementation_plan, plan__templates_architecture, plan__templates_data_model, plan__templates_ai_handoff [EXTRACTED 1.00]
- **Sanayin practice session flow** — plan_sanayin_architecture_notificationservice, plan_sanayin_architecture_sanayinscreen, plan_sanayin_architecture_sanayincontroller, plan_sanayin_architecture_practicerepository, plan_sanayin_architecture_textmatcher, plan_sanayin_architecture_practicequestionbuilder [EXTRACTED 1.00]
- **Null-on-failure AI service implementations** — plan_lai_architecture_geminiaiservice, plan_lai_architecture_nullaiservice, plan_offline_lai_architecture_edgeailocalllmservice, plan_offline_lai_architecture_nulllocalllmservice [INFERRED 0.85]
- **Lai online reliability fix chain** — plan_2026_12_03_lai_online_fix, plan_2026_12_04_secrets_launch, plan_2026_12_05_lai_voice_pakiulit, plan_2026_12_03_lai_online_fix_vscode_launch [INFERRED 0.85]
- **Scam Shield pre-reading warning flow** — plan_scam_shield_implementation_plan_scamdetector, plan_scam_shield_implementation_plan_basahin_scam_integration, plan_scam_shield_ai_handoff_scamwarningcard, plan_scam_shield_prd_proceed_or_cancel_choice [INFERRED 0.85]

## Communities (144 total, 13 thin omitted)

### Community 0 - "UI Strings (StringsFil)"
Cohesion: 0.00
Nodes (406): addedByFamily, addedBySenior, addMedicine, addTime, alertAppointment, alertBill, alertCustom, alertFootnote (+398 more)

### Community 1 - "Spoken Reply Templates"
Cohesion: 0.01
Nodes (137): aiBusy, aiFailed, aiKeyProblem, aiNotConfigured, aiSlow, alertQuestion, alertTitle, askNotFoundOffline (+129 more)

### Community 2 - "Theme Design Tokens"
Cohesion: 0.01
Nodes (128): accent, accentSoft, AlalayTheme, answerHeight, answerIndent, avatar, avatarLg, background (+120 more)

### Community 3 - "Setup Controller"
Cohesion: 0.02
Nodes (97): _adjust, _announceStep, back, canFinish, canProceed, chooseLanguage, chooseLock, choosePitchPreset (+89 more)

### Community 4 - "Test Fakes"
Cohesion: 0.02
Nodes (105): alarmsOf, answerDocumentQuestion, applied, applySettings, authenticate, available, cancel, cancelDownload (+97 more)

### Community 5 - "Basahin Controller"
Cohesion: 0.02
Nodes (86): acceptDateOffer, _active, ai, ask, askBySpeech, BasahinPhase, biggerText, call911 (+78 more)

### Community 6 - "Lai Controller"
Cohesion: 0.03
Nodes (71): _add, ai, aiMissing, _answerLocal, _ask, askClearChat, _askDelete, _busy (+63 more)

### Community 7 - "Setup Step Widgets"
Cohesion: 0.04
Nodes (58): SetupController, SetupStep, build, didChangeAppLifecycleState, initState, _add, _again, build (+50 more)

### Community 8 - "App Settings Model"
Cohesion: 0.03
Nodes (57): AppLanguage, AppThemeMode, autoSave, consentDate, consentVersion, copyWith, dbValue, defaultPitch (+49 more)

### Community 9 - "Visual Render Tests"
Cohesion: 0.06
Nodes (32): AppDatabase, database, main, db, openTestDatabase, db, main, now (+24 more)

### Community 10 - "medicine_repository.dart"
Cohesion: 0.12
Nodes (13): accept, activeOn, add, _clock, _database, _db, _deactivate, getById (+5 more)

### Community 11 - "DI Root (app.dart)"
Cohesion: 0.05
Nodes (49): ai, AlalayApp, _AlalayMaterialApp, build, calls, camera, clock, database (+41 more)

### Community 12 - "Sanayin daily recall practice"
Cohesion: 0.13
Nodes (18): Sanayin architecture, PracticeItem Leitner transitions, PracticeQuestionBuilder (pure nlp class), PracticeRepository (sync, recordAnswer, addLog), SanayinController (session state machine), SanayinScreen, TextMatcher.answerMatches, practice_logs.box column (schema v3 -> v4) (+10 more)

### Community 13 - "Planning System & Brand Docs"
Cohesion: 0.10
Nodes (26): Launcher icon (tier S), flutter_launcher_icons adaptive icon config, Template: DATA_MODEL, Data model safety checks (no dose, DbCodec, eraseAllData order), Template: PRD, Brand + dark theme: acceptance criteria, Brand + dark theme: AI handoff, Measured type scale (ascender/0.74 x 1.331) (+18 more)

### Community 14 - "main_shell.dart"
Cohesion: 0.10
Nodes (17): HomeController, SettingsController, ShellController, _routeReminderTaps, build, FeaturesScreen, build, HomeScreen (+9 more)

### Community 15 - "prompts.dart"
Cohesion: 0.12
Nodes (15): documentSchema, documentSystemInstruction, documentUserTurn, _enum, everydayReplyInstruction, history, IntentRequest, intentSchema (+7 more)

### Community 16 - "Model & Repository Tests"
Cohesion: 0.06
Nodes (28): ValidationException, consent, expectInvalid, main, invalidField, main, now, main (+20 more)

### Community 17 - "Library Controller"
Cohesion: 0.04
Nodes (45): _afterUnlock, cancel, canRelock, canUseFingerprint, categoryOrder, _clock, confirm, delete (+37 more)

### Community 18 - "caption_view.dart"
Cohesion: 0.06
Nodes (31): AlalayGlyph, BigActionButton, build, color, height, hint, icon, label (+23 more)

### Community 19 - "Paalala Controller Logic"
Cohesion: 0.04
Nodes (42): answer, answeredAt, _clock, confirmNearestMedicine, _current, _dateEntries, _entries, exactAlarmsDenied (+34 more)

### Community 20 - "Motion Widgets"
Cohesion: 0.05
Nodes (39): build, child, LightSurface, AnimatedReveal, build, child, show, build (+31 more)

### Community 21 - "Basahin Screen"
Cohesion: 0.05
Nodes (50): _Aiming, _askTyped, _Brackets, _c, child, _ControlTile, createState, _DarkTopBar (+42 more)

### Community 22 - "Profile Controller"
Cohesion: 0.05
Nodes (39): biggerText, cancelErase, confirmErase, _erase, EraseStep, _family, fasterVoice, feedback (+31 more)

### Community 23 - "Screen Widget Tests"
Cohesion: 0.09
Nodes (17): c, clock, database, feedback, info, items, main, memories (+9 more)

### Community 24 - "AI Layer Architecture Docs"
Cohesion: 0.05
Nodes (40): Lai Addendum 2026-12-02 Checks (Gemini REST, cap, history, masking), HttpGeminiClient (Gemini REST, x-goog-api-key), LocalQuestions (clock, date, reminders, help answered on phone), NameMask ([PANGALANn] masking before Gemini), AiInteractionRepository (ai_interactions log, daily cap), AiJsonValidator (rejects doses, invalid dates), AiService (abstract AI interface), BasahinController (BA-06 document Q&A) (+32 more)

### Community 25 - "Paalala & History Screens"
Cohesion: 0.08
Nodes (23): active, _Alert, alertIcon, alertLabel, _Answers, _BigButton, c, child (+15 more)

### Community 26 - "Sanayin Controller"
Cohesion: 0.05
Nodes (38): accept, answer, _asked, _builder, _clock, _current, dispose, dontRemember (+30 more)

### Community 27 - "Custom Painters"
Cohesion: 0.05
Nodes (34): bottom, build, caption, captionDot, centerTitle, child, color, filled (+26 more)

### Community 28 - "Logo & Camera Guidance"
Cohesion: 0.07
Nodes (26): AlalayLogo, AlalayLogoTone, build, color, colorsFor, fontFamily, fullBox, letter (+18 more)

### Community 29 - "Speech Service"
Cohesion: 0.05
Nodes (30): errorCode, finalWait, _finish, _finishWithLastWords, hasFilipinoLocale, hasText, init, languageUnavailable (+22 more)

### Community 30 - "Settings Controller"
Cohesion: 0.04
Nodes (36): _apply, cancelModelDownload, dispose, _disposed, downloadModel, _feedback, _local, modelAvailable (+28 more)

### Community 31 - "Date Parser"
Cohesion: 0.06
Nodes (34): _alas, _ambiguousMonths, _ampm, _build, _clock, date, DateMatch, dateTime (+26 more)

### Community 32 - "Gemini AI Service"
Cohesion: 0.11
Nodes (13): AiFailure, answerDocumentQuestion, extractIntent, failed, lastFailure, phraseEverydayReply, reachable, serverReached (+5 more)

### Community 33 - "Reminder Model"
Cohesion: 0.06
Nodes (34): alarmId, attempts, confirm, _copy, copyWith, _dailyRule, dbValue, dueAt (+26 more)

### Community 34 - "Medicine Model"
Cohesion: 0.06
Nodes (34): accepted, active, addedBy, compareTo, copyWith, DailyTime, dbValue, durationDays (+26 more)

### Community 35 - "Controller Tests (TTS)"
Cohesion: 0.06
Nodes (31): FlutterTtsService, TtsService, controller, database, feedback, main, repository, tts (+23 more)

### Community 36 - "Library & Memory Edit Screens"
Cohesion: 0.06
Nodes (31): LibraryController, Medicine, build, c, categoryIcon, categoryLabel, createState, dispose (+23 more)

### Community 37 - "camera_guidance.dart"
Cohesion: 0.17
Nodes (10): brightness, CameraHint, darkThreshold, evaluate, FrameStats, GuidanceRules, lineCount, median (+2 more)

### Community 38 - "Lai & NLP Tests"
Cohesion: 0.06
Nodes (26): c, calls, cFamily, cFeedback, chat, clock, cPaalala, cPermissions (+18 more)

### Community 39 - "NLP Unit Tests"
Cohesion: 0.07
Nodes (17): main, main, now, main, now, main, main, now (+9 more)

### Community 40 - "Schema & Profile Tests"
Cohesion: 0.08
Nodes (17): clock, database, family, feedback, library, lock, main, memories (+9 more)

### Community 41 - "App Routes"
Cohesion: 0.07
Nodes (16): AppRoutes, basahin, home, initialRoute, kasaysayan, memoryEdit, navigatorKey, onGenerateInitialRoutes (+8 more)

### Community 42 - "pakinggan_controller_test.dart"
Cohesion: 0.08
Nodes (19): clock, controller, db, feedback, main, memories, permissions, speech (+11 more)

### Community 43 - "Practice Item Model"
Cohesion: 0.07
Nodes (28): afterCorrect, afterWrong, answerKeywords, box, _copy, copyWith, dbValue, fromDb (+20 more)

### Community 44 - "Cards & Icons"
Cohesion: 0.25
Nodes (7): build, hint, HomeActionCard, icon, label, onPressed, soft

### Community 45 - "practice_question_builder.dart"
Cohesion: 0.11
Nodes (16): answerOf, build, itemLocationDays, keywords, _matcher, _monthsEn, noteDays, PracticeQuestion (+8 more)

### Community 46 - "Document Rules"
Cohesion: 0.07
Nodes (27): amount, _amountDueWords, AmountMatch, amounts, answerOffline, _checkupWords, classify, _clip (+19 more)

### Community 47 - "render_test.dart"
Cohesion: 0.10
Nodes (17): boundary, bytes, _dark, database, flutterRoot, icons, load, _loadFonts (+9 more)

### Community 48 - "Notification Service"
Cohesion: 0.07
Nodes (18): _android, appointmentChannelId, cancel, canScheduleExact, init, launchReminderId, medicineChannelId, pendingIds (+10 more)

### Community 49 - "Lai Screen"
Cohesion: 0.07
Nodes (25): _below, _c, controller, createState, dispose, enabled, _entries, filled (+17 more)

### Community 50 - "main_shell.dart"
Cohesion: 0.08
Nodes (20): LaiController, build, createState, dispose, icon, index, initState, isLai (+12 more)

### Community 51 - "Sanayin Screen"
Cohesion: 0.09
Nodes (24): SanayinController, _BottomActions, build, children, createState, _Cta, current, dispose (+16 more)

### Community 52 - "Test Pump Helper"
Cohesion: 0.04
Nodes (41): SpeechService, SpeechToTextService, bill, c, calls, camera, clock, database (+33 more)

### Community 53 - "TTS Service"
Cohesion: 0.08
Nodes (21): applySettings, end, _engine, englishFallbackTag, englishTag, filipinoTags, _guard, _injected (+13 more)

### Community 54 - "Parsed Intent Model"
Cohesion: 0.08
Nodes (24): AppScreen, category, content, copyWith, dateTime, dbValue, intent, IntentPath (+16 more)

### Community 55 - "Reminder Repository"
Cohesion: 0.08
Nodes (23): addResponse, allResponses, _clock, _database, _db, delete, forDay, forMemory (+15 more)

### Community 56 - "Camera Service"
Cohesion: 0.08
Nodes (18): _averageLuma, capture, close, _controller, isOpen, _lastSample, _measure, _measuring (+10 more)

### Community 57 - "Home Controller"
Cohesion: 0.08
Nodes (19): _clock, dispose, _disposed, greetingFor, load, _loaded, _medicines, nextPracticeAt (+11 more)

### Community 58 - "Pakinggan Controller"
Cohesion: 0.09
Nodes (18): clear, _clock, dispose, _disposed, _error, feedback, hasTranscript, _listening (+10 more)

### Community 59 - "name_mask.dart"
Cohesion: 0.20
Nodes (7): mask, NameMask, _names, _titles, _token, unmask, unmaskOrNull

### Community 60 - "Family Link Model"
Cohesion: 0.09
Nodes (19): copyWith, dbValue, familyConsentDate, FamilyLink, familyMayAddMedicine, familyPhone, FamilyShareItem, fromMap (+11 more)

### Community 61 - "Memory Repository"
Cohesion: 0.09
Nodes (19): _categoryFilter, _database, _db, delete, findLatestByItem, findLatestByText, fuzzyScanLimit, getById (+11 more)

### Community 62 - "DB Schema"
Cohesion: 0.10
Nodes (20): aiInteractions, allTables, chatMessages, _chatMessagesTable, _createTables, familyLink, familyMessages, medicines (+12 more)

### Community 63 - "Urgent Alert & Header"
Cohesion: 0.10
Nodes (13): build, ComingSoonScreen, title, build, greeting, HomeHeader, _SpeakerDisc, build (+5 more)

### Community 64 - "Gemini HTTP Client"
Cohesion: 0.11
Nodes (17): _apiKey, baseUrl, _errorReason, fromUser, GeminiClient, GeminiTurn, generate, _http (+9 more)

### Community 65 - "Memory Model"
Cohesion: 0.10
Nodes (19): active, category, content, copyWith, createdAt, dbValue, eventDate, fromDb (+11 more)

### Community 66 - "Pakinggan Screen"
Cohesion: 0.18
Nodes (12): BasahinController, PakingganController, SpokenReplyMixin, build, build, _controller, createState, dispose (+4 more)

### Community 67 - "Lai Message Model"
Cohesion: 0.11
Nodes (17): at, copyWith, failed, fallback, fromMap, id, isUser, kind (+9 more)

### Community 68 - "chat_repository_test.dart"
Cohesion: 0.22
Nodes (5): at, chat, database, main, msg

### Community 69 - "Local LLM Tests"
Cohesion: 0.11
Nodes (17): answer, cancelInstall, delay, dir, generate, goodSha, install, installedNow (+9 more)

### Community 70 - "Brand Icon Tests"
Cohesion: 0.11
Nodes (15): bytes, canvas, _densities, image, load, loader, _loadLogoFont, main (+7 more)

### Community 71 - "settings_screen.dart"
Cohesion: 0.08
Nodes (24): ProfileController, build, createState, initState, PamilyaScreen, _PamilyaScreenState, build, ProfileScreen (+16 more)

### Community 72 - "Encrypted App Database"
Cohesion: 0.11
Nodes (11): close, createKey, DatabaseKeyStore, db, deleteKey, fileName, _keyName, openEncrypted (+3 more)

### Community 73 - "Local LLM Service"
Cohesion: 0.11
Nodes (15): available, cancelDownload, cancelInstall, download, _engine, generate, install, installed (+7 more)

### Community 74 - "Spoken Reply Mixin"
Cohesion: 0.08
Nodes (18): _caption, dispose, _disposed, feedback, isSpeaking, repeatCaption, repeatSlower, _replay (+10 more)

### Community 75 - "Chat Bubbles"
Cohesion: 0.11
Nodes (16): below, build, color, DatePill, icon, label, LaiAvatar, LaiBubble (+8 more)

### Community 76 - "AI Interaction Model"
Cohesion: 0.11
Nodes (17): AiInteraction, AiPath, AiTask, copyWith, createdAt, fromMap, id, intent (+9 more)

### Community 77 - "Practice Repository"
Cohesion: 0.11
Nodes (15): addLog, allLogs, _builder, dailyLimit, _database, _db, dueItems, forSource (+7 more)

### Community 78 - "Text Matcher"
Cohesion: 0.12
Nodes (16): _accents, allowedDistance, answerMatches, containsKeyword, levenshtein, lineCoverage, _min3, normalize (+8 more)

### Community 79 - "../../utils/logger.dart"
Cohesion: 0.22
Nodes (5): enabled, FeedbackPattern, _hasVibrator, timings, vibrate

### Community 80 - "App Config"
Cohesion: 0.12
Nodes (15): aiConnectTimeout, aiTemperature, aiTimeout, AppConfig, chatContextTurns, chatHistoryLimit, consentVersion, dailyAiRequestCap (+7 more)

### Community 81 - "Family Message Model"
Cohesion: 0.12
Nodes (15): body, dbValue, FamilyMessage, FamilyMessageType, fromDb, fromMap, id, isExpired (+7 more)

### Community 82 - "Gemini Service Tests"
Cohesion: 0.18
Nodes (5): ai, callsToday, client, main, now

### Community 83 - "Edge AI Engine"
Cohesion: 0.13
Nodes (10): _cancel, cancelInstall, EdgeAiEngine, generate, init, install, isInstalled, uninstall (+2 more)

### Community 84 - "Lock Service"
Cohesion: 0.12
Nodes (11): _auth, authenticate, canUseFingerprint, checkPin, clearPin, hasPin, _local, _pinKey (+3 more)

### Community 85 - "Lock Gate UI"
Cohesion: 0.12
Nodes (15): build, _checking, child, children, createState, _erase, flat, _Key (+7 more)

### Community 86 - "paalala_controller_test.dart"
Cohesion: 0.09
Nodes (18): c, clock, database, feedback, firstMedicine, main, medicines, memories (+10 more)

### Community 87 - "2026-12-05 · Gemini adapter owns name masking, the online switch and the quote check"
Cohesion: 0.29
Nodes (6): 2026-12-05 · Gemini adapter owns name masking, the online switch and the quote check, Change, Follow-up (not in this change), Phone check (pending), Tests, Why

### Community 88 - "Gemini Client Tests"
Cohesion: 0.17
Nodes (8): GeminiHttpException, client, main, reply, seen, seenBody, server, status

### Community 89 - "Practice Log Model"
Cohesion: 0.14
Nodes (12): askedAt, box, dbValue, fromDb, fromMap, id, practiceItemId, PracticeLog (+4 more)

### Community 90 - "Detected Date Model"
Cohesion: 0.14
Nodes (11): date, DateLabel, DetectedDate, hashCode, hasTime, label, offersReminder, operator (+3 more)

### Community 91 - "Scanned Document Model"
Cohesion: 0.14
Nodes (12): capturedAt, fullText, height, isEmpty, left, lines, _ordered, rowTolerance (+4 more)

### Community 92 - "setup_screen.dart"
Cohesion: 0.09
Nodes (18): _BottomBar, createState, current, dispose, _finish, forwardEnabled, forwardLabel, forwardLabelFor (+10 more)

### Community 93 - "List Row & Tag Pill"
Cohesion: 0.14
Nodes (13): build, divider, icon, label, ListRow, onTap, PillTone, semanticLabel (+5 more)

### Community 94 - "OCR Service"
Cohesion: 0.17
Nodes (7): deleteQuietly, dispose, _engine, measureFrame, readFile, _recognizer, toDocument

### Community 95 - "Reminder Response Model"
Cohesion: 0.15
Nodes (11): answer, answeredAt, dbValue, fromDb, fromMap, fromSpoken, id, ReminderAnswer (+3 more)

### Community 96 - "PaalalaController"
Cohesion: 0.14
Nodes (13): PaalalaController, build, createState, _Empty, initState, KasaysayanScreen, _KasaysayanScreenState, _tab (+5 more)

### Community 97 - "Reminder Rows"
Cohesion: 0.15
Nodes (9): ReminderEntry, at, build, divider, entry, reminderIcon, reminderPill, ReminderRow (+1 more)

### Community 98 - "Validation & DbCodec"
Cohesion: 0.17
Nodes (10): DbCodec, dosePattern, emptyToNull, field, fromBool, fromDate, message, toBool (+2 more)

### Community 99 - "Safety Rules"
Cohesion: 0.17
Nodes (9): _accents, check, isMedical, isUrgent, _medical, normalize, _re, SafetyVerdict (+1 more)

### Community 100 - "Scam Detector"
Cohesion: 0.17
Nodes (10): check, indicators, isScam, _pinOrOtp, _prizeClaim, safe, ScamCheckResult, ScamDetector (+2 more)

### Community 101 - "State"
Cohesion: 0.09
Nodes (23): BasahinScreen, _BasahinScreenState, _SearchField, _SearchFieldState, _Frame, _FrameState, _OfflineModelRow, _OfflineModelRowState (+15 more)

### Community 102 - "Architecture Tests"
Cohesion: 0.18
Nodes (7): dartFiles, expectNone, importsFrom, main, sqfliteImport, widgetImports, main

### Community 103 - "Document Answer Model"
Cohesion: 0.18
Nodes (9): AiDocumentAnswer, answer, copyWith, dates, found, fromMap, quotedLine, toMap (+1 more)

### Community 104 - "Permission Service"
Cohesion: 0.18
Nodes (6): _handler, _map, openSettings, request, status, _system

### Community 105 - "Lai Online Fix Plans"
Cohesion: 0.22
Nodes (9): Lai showed Offline on a phone with internet (fix), AiService.lastFailure (AiFailure) / GeminiHttpException, .vscode/launch.json passing secrets.json, Launch fails without secrets.json (fix), Lai said Pakiulit po? on a phone with internet (fix), AppLogger writes to logcat via debugPrint (text-free logs), Gemini medical_advice/urgent intents handled in LaiController, proguard-rules.pro -dontwarn for unbundled ML Kit recognizers (+1 more)

### Community 106 - "Shell Controller"
Cohesion: 0.20
Nodes (6): AppTab, index, select, selectIndex, _tab, tabFor

### Community 107 - "alalay_icons.dart"
Cohesion: 0.13
Nodes (12): AlalayIcon, build, _cache, color, glyph, _glyphs, paint, pathFor (+4 more)

### Community 108 - "Pill Segments"
Cohesion: 0.20
Nodes (7): build, children, labels, onSelected, PillSegments, selected, semanticLabels

### Community 109 - "Lai & Pakinggan Requirements"
Cohesion: 0.13
Nodes (13): Lai AI Handoff, Lai Chat Data Model (schema v7), Lai Chatbot PRD, CH-10 Everyday questions (online short answer), Offline Lai AI Handoff, Offline Lai Architecture, Offline Lai Implementation Plan, Offline Lai (on-device AI) PRD (+5 more)

### Community 110 - "motion_test.dart"
Cohesion: 0.12
Nodes (8): hi, la, lb, lo, main, _ratio, _host, main

### Community 111 - "Null Local LLM"
Cohesion: 0.22
Nodes (6): available, cancelDownload, download, installed, remove, reply

### Community 113 - "Local Questions"
Cohesion: 0.29
Nodes (4): LocalQuestion, LocalQuestions, match, _tail

### Community 114 - "offline_intent_parser.dart"
Cohesion: 0.13
Nodes (13): _article, _blankToNull, _clean, _dates, _isGenericMedicine, _lockWords, parse, _reminderTitle (+5 more)

### Community 115 - "Clock"
Cohesion: 0.47
Nodes (5): advance, Clock, FixedClock, _now, SystemClock

### Community 116 - "home_controller_test.dart"
Cohesion: 0.18
Nodes (8): addDueQuestion, addReminder, clock, database, home, main, practice, reminders

### Community 117 - "../models/memory.dart"
Cohesion: 0.25
Nodes (5): AiJsonValidator, cleanJson, document, intent, reply

### Community 118 - "gemini_service.dart"
Cohesion: 0.12
Nodes (13): AiLogCallback, _alternating, answerDocumentQuestion, _classify, _client, _countCallsToday, DailyAiCountQuery, extractIntent (+5 more)

### Community 119 - "Lai Acceptance Criteria"
Cohesion: 0.40
Nodes (3): Lai Acceptance Criteria, CH-11 Urgent call/911 buttons, never auto-dial, CH-12 Core phrases work offline

### Community 120 - "VoidCallback"
Cohesion: 0.07
Nodes (24): build, extra, FeatureRow, hint, icon, label, onPressed, primary (+16 more)

### Community 123 - "UI redesign v2 AI handoff"
Cohesion: 0.22
Nodes (8): UI redesign v2 acceptance criteria, UI redesign v2 AI handoff, UI redesign v2 implementation plan, Shared widgets (AlalayLogo, LaiIcon, ListRow, TagPill, PillChip, PillSegments, ListCard), UI redesign v2 PRD, UI redesign reference map, Design reference SVGs (55 screens x Light/Dark, 390x844), Family-side screens not built (no backend)

### Community 124 - "AI Code Review Plan"
Cohesion: 0.67
Nodes (3): AI code review, CI and auto-merge, Gemini free-tier PR reviewer via OpenAI-compatible endpoint, Auto-merge gate excluding protected paths

### Community 125 - "list_card.dart"
Cohesion: 0.17
Nodes (11): build, headline, icon, label, ListCard, onPressed, onTap, SmallPill (+3 more)

### Community 126 - "Paalala AI Handoff"
Cohesion: 0.43
Nodes (7): Paalala Acceptance Criteria, Paalala AI Handoff, Paalala Architecture, Paalala Data Model (schema v3), Paalala Implementation Plan, Paalala (confirm-only reminders) PRD, PA-05 Repeat every 10 min, max 3, then missed

### Community 127 - "family_repository.dart"
Cohesion: 0.08
Nodes (18): clear, _database, _db, insert, recent, update, addMessage, _database (+10 more)

### Community 129 - "CustomPainter"
Cohesion: 0.40
Nodes (4): _BracketPainter, AlalayIconPainter, AlalayLogoPainter, _WaveEdgePainter

### Community 132 - "ScamDetector / ScamCheckResult / ScamIndicator"
Cohesion: 0.24
Nodes (9): Scam Shield acceptance criteria, Bills/medicine labels must not false-positive, Scam Shield AI handoff, _ScamWarningCard in BasahinScreen, Scam Shield implementation plan, BasahinController.showDocument scam check (proceedReadingFlagged / dismissScamWarning), ScamDetector / ScamCheckResult / ScamIndicator, Scam & Fraud Shield PRD (BA-11) (+1 more)

### Community 134 - "ai_interaction_repository.dart"
Cohesion: 0.22
Nodes (6): aiCallsToday, allLogsForExport, _clock, _database, _db, record

### Community 138 - "Sanayin AI handoff"
Cohesion: 0.29
Nodes (9): Sanayin acceptance criteria, Sanayin AI handoff, PinnedConfirm answer buttons commented out (known issue), Notification payload 'practice' routes to /sanayin, NotificationService daily practice alarm, Sanayin data model, Sanayin implementation plan, Phase 8: acceptance and phone check (not started) (+1 more)

### Community 140 - "NotificationService"
Cohesion: 0.67
Nodes (3): FlutterNotificationService, NotificationService, FakeNotifications

### Community 141 - "PLAN README: feature planning for Alalay"
Cohesion: 0.11
Nodes (17): Plan: Create CLAUDE.md, PinnedConfirm._AnswerButtons commented out (known issue), Privacy model (Keystore key, [PANGALAN] masking, photo deletion, lock scope), Plan: Feature-by-feature planning system, Pamilya vs PRD 12 non-goal conflict, Template: ACCEPTANCE_CRITERIA, Definition of Done (format, analyze, test, check_replies, acceptance-check, phone), UI/accessibility checks (CC-01, CC-02, NF-06, NF-07) (+9 more)

## Knowledge Gaps
- **2903 isolated node(s):** `database`, `queue`, `deletedPaths`, `fail`, `available` (+2898 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 3096 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **13 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppDatabase` connect `Visual Render Tests` to `ai_interaction_repository.dart`, `medicine_repository.dart`, `DI Root (app.dart)`, `Model & Repository Tests`, `Screen Widget Tests`, `Controller Tests (TTS)`, `Lai & NLP Tests`, `Schema & Profile Tests`, `pakinggan_controller_test.dart`, `render_test.dart`, `Test Pump Helper`, `Reminder Repository`, `Memory Repository`, `chat_repository_test.dart`, `Encrypted App Database`, `Practice Repository`, `paalala_controller_test.dart`, `home_controller_test.dart`, `family_repository.dart`?**
  _High betweenness centrality (0.027) - this node is a cross-community bridge._
- **What connects `database`, `queue`, `deletedPaths` to the rest of the system?**
  _2903 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `UI Strings (StringsFil)` be split into smaller, more focused modules?**
  _Cohesion score 0.004914004914004914 - nodes in this community are weakly interconnected._
- **Why does `SettingsController` connect `main_shell.dart` to `Pakinggan Screen`, `Setup Controller`, `Controller Tests (TTS)`, `Basahin Controller`, `Lai Controller`, `settings_screen.dart`, `State`, `Visual Render Tests`, `Lai & NLP Tests`, `DI Root (app.dart)`, `Schema & Profile Tests`, `Library Controller`, `Paalala Controller Logic`, `Test Pump Helper`, `Profile Controller`, `Screen Widget Tests`, `Sanayin Controller`, `Settings Controller`?**
  _High betweenness centrality (0.017) - this node is a cross-community bridge._
- **Should `Spoken Reply Templates` be split into smaller, more focused modules?**
  _Cohesion score 0.014492753623188406 - nodes in this community are weakly interconnected._
- **Why does `AlalayApp` connect `DI Root (app.dart)` to `PaalalaController`, `Controller Tests (TTS)`, `Visual Render Tests`, `NotificationService`, `main_shell.dart`, `Clock`, `Test Pump Helper`, `Basahin Screen`?**
  _High betweenness centrality (0.014) - this node is a cross-community bridge._
- **Should `Theme Design Tokens` be split into smaller, more focused modules?**
  _Cohesion score 0.014925373134328358 - nodes in this community are weakly interconnected._