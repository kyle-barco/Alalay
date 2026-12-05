# Graph Report - Alalay  (2026-12-06)

## Corpus Check
- 257 files · ~138,936 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 22 file(s) not represented in the graph (top: .xml 13, (none) 5, .properties 2)

## Summary
- 4108 nodes · 5992 edges · 166 communities (146 shown, 20 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 38 edges (avg confidence: 0.82)
- Token cost: 639,021 input · 0 output

## Graph Freshness
- Built from commit: `d7ac00ee`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- UI Strings (StringsFil)
- Spoken Replies (ReplyTemplates)
- Theme Design Tokens
- Test Fakes
- Setup Controller
- Basahin Controller
- Repository & Parser Tests
- Lai Controller
- Screen & Template Tests
- App Settings Model
- Setup Steps UI
- Project Rules (CLAUDE.md)
- Motion Widgets
- AlalayApp
- Library Controller
- Basahin Screen Parts
- Paalala Controller
- Profile Controller
- package:flutter/material.dart
- setup_controller_test.dart
- Gemini REST Client
- Paalala & History Screens
- Sanayin Controller
- App Bootstrap (main/app)
- Speech Service
- ProfileController
- Page Header
- Gemini AI Service
- Settings Controller
- Medicine Model
- Date Parser
- Reminder Model
- Library & Memory Edit Screens
- State
- sanayin_controller_test.dart
- Local LLM & Architecture Tests
- App Routes
- fade_on_change.dart
- Notification Service
- family_repository.dart
- main_shell.dart
- Practice Item Model
- Document Rules
- Lai Screen
- Alalay Logo
- Sanayin Plan Docs
- pakinggan_controller_test.dart
- basahin_controller_test.dart
- Sanayin Screen
- Test App Pump Helper
- TTS Service
- Parsed Intent Model
- Reminder Repository
- Camera Service
- Lai & Date Parser Tests
- Pubspec Dependencies
- Home Controller
- Pakinggan Controller
- family_repository.dart
- Setup Screen
- Family Link Model
- Local LLM Service
- Memory Repository
- Launcher & Notification Icons
- gemini_service.dart
- Lock Service
- Database Schema
- render_test.dart
- Alalay Icons Painter
- Memory Model
- Lai Message Model
- Practice Repository
- brand_icons_test.dart
- App Database (SQLCipher)
- Spoken Reply Mixin
- Chat Bubbles
- AI Interaction Model
- paalala_controller_test.dart
- Library & Profile Tests
- App Config
- Gemini Prompts
- Family Message Model
- Text Matcher
- Edge AI Engine
- Pakinggan Screen
- Medicine Repository
- Lock Gate
- PLAN Workflow Docs
- VoidCallback
- Clock
- Android MainActivity
- Practice Log Model
- Detected Date Model
- Scanned Document Model
- Caption View
- List Row
- Online/Offline AI Fallback Plan
- Launcher Icon Config
- Reminder Rows
- Reminder Response Model
- highlighted_text.dart
- README Overview
- OCR Service
- Validation & DbCodec
- Local Questions & Calls
- Camera Guidance
- Practice Question Builder
- Safety Rules
- Scam Detector
- List Card
- Document Answer Model
- gemini_service_test.dart
- Lai AI Layer Plan
- Paalala Notification Plan
- Pakinggan & Scam Shield Plan
- Shell Controller
- Name Mask
- Pill Segments
- dart:io
- Brand & Dark Mode Plan
- Gemini Key Hardening
- Paalala Acceptance
- Feedback Service
- Chat History Data Plan
- Dev Dependencies
- offline_intent_parser.dart
- Null Local LLM
- Logger
- AI JSON Validator
- permission_service.dart
- Offline Lai Acceptance
- Pubspec Metadata
- Pubspec Fonts & Assets
- Analysis Options
- Lai Online Fixes
- Paalala Handoff
- MCP Config
- Edge AI Engine Plan
- Pakinggan Handoff
- AlalayColors Extension
- Dart Test Config
- App Permission Model
- AI Adapter Masking Plan
- Basahin Scam Plan
- Colors Context Extension
- AI Code Review Plan
- Secrets Launch Fix
- Web Notification Fix
- Theme Mode Setting
- UI Reference Map
- Pubspec Flutter SDK
- graphify Rules
- CLAUDE.md Plan
- AlalayIcon Glyphs
- confirm_card.dart
- package:flutter_test/flutter_test.dart
- gemini_client_test.dart
- synonyms.dart
- 2026-12-06 · Setup: PIN step, text sizes, "Magpatuloy" (tier S)
- main.dart

## God Nodes (most connected - your core abstractions)
1. `AppDatabase` - 36 edges
2. `AlalayApp` - 31 edges
3. `SetupController` - 30 edges
4. `build` - 29 edges
5. `SettingsController` - 29 edges
6. `dependencies` - 26 edges
7. `PaalalaController` - 21 edges
8. `Alalay Brand Mark (gold 'i' person glyph)` - 20 edges
9. `ProfileController` - 17 edges
10. `HomeController` - 17 edges

## Surprising Connections (you probably didn't know these)
- `Phase layer order (model -> repository -> service -> controller -> view -> wiring)` --semantically_similar_to--> `Feature checklist (9 steps)`  [INFERRED] [semantically similar]
  PLAN/_templates/IMPLEMENTATION_PLAN.md → CLAUDE.md
- `main` --references--> `SetupController`  [EXTRACTED]
  test/views/setup_screen_test.dart → lib/controllers/setup_controller.dart
- `UI / accessibility checklist (CC-01, CC-02, NF-06, NF-07)` --conceptually_related_to--> `Global textScaler (SettingsController.textScale 1.0-2.2x)`  [INFERRED]
  PLAN/_templates/ACCEPTANCE_CRITERIA.md → CLAUDE.md
- `Data model template` --conceptually_related_to--> `Name masking ([PANGALAN]) in GeminiAiService`  [INFERRED]
  PLAN/_templates/DATA_MODEL.md → CLAUDE.md
- `main` --references--> `SetupController`  [EXTRACTED]
  test/visual/render_test.dart → lib/controllers/setup_controller.dart

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Brand and dark theme system** — plan_brand_dark_architecture_alalay_colors, plan_brand_dark_architecture_alalay_logo, plan_brand_dark_architecture_alalay_icon, plan_brand_dark_architecture_light_surface, plan_brand_dark_architecture_theme_mode_setting [EXTRACTED 1.00]
- **Privacy and security rules** — claude_name_masking, claude_media_lifecycle, claude_lock_scope, claude_keystore_secrets, claude_callservice_dialer_only [EXTRACTED 1.00]
- **AiService implementations and consumers** — plan_lai_architecture_aiservice, plan_lai_architecture_geminiaiservice, plan_lai_architecture_nullaiservice [EXTRACTED 1.00]
- **LocalLlmService implementations** — plan_offline_lai_architecture_locallmservice, plan_offline_lai_architecture_edgeailocalllmservice, plan_offline_lai_architecture_nullllmservice, plan_offline_lai_implementation_plan_fakelocalllm [EXTRACTED 1.00]
- **Paalala alert to answer flow** — plan_paalala_architecture_notificationservice, plan_paalala_architecture_paalalacontroller, plan_paalala_architecture_paalalascreen, plan_paalala_architecture_reminderrepository [EXTRACTED 1.00]
- **PLAN feature document set (PRD, implementation plan, acceptance criteria, handoff, architecture, data model)** — plan__templates_prd_template, plan__templates_implementation_plan_template, plan__templates_acceptance_criteria_template, plan__templates_ai_handoff_template, plan__templates_architecture_template, plan__templates_data_model_template [EXTRACTED 1.00]
- **Alalay core voice features** — readme_basahin, readme_usapan, readme_paalala, readme_sanayin [EXTRACTED 1.00]
- **Sanayin session flow** — plan_sanayin_architecture_sanayincontroller, plan_sanayin_architecture_practicerepository, plan_sanayin_architecture_practicequestionbuilder, plan_sanayin_architecture_textmatcher [EXTRACTED 1.00]
- **Scam shield pre-read flow** — plan_scam_shield_implementation_plan_scamdetector, plan_scam_shield_implementation_plan_basahincontroller, plan_scam_shield_implementation_plan_basahinscreen [EXTRACTED 1.00]
- **AI answer fallback chain (Gemini -> local Gemma -> offline rules)** — claude_geminiaiservice, claude_localllmservice, claude_nullaiservice, claude_ai_null_fallback [INFERRED 0.85]

## Communities (166 total, 20 thin omitted)

### Community 0 - "UI Strings (StringsFil)"
Cohesion: 0.00
Nodes (407): addedByFamily, addedBySenior, addMedicine, addTime, alertAppointment, alertBill, alertCustom, alertFootnote (+399 more)

### Community 1 - "Spoken Replies (ReplyTemplates)"
Cohesion: 0.01
Nodes (137): aiBusy, aiFailed, aiKeyProblem, aiNotConfigured, aiSlow, alertQuestion, alertTitle, askNotFoundOffline (+129 more)

### Community 2 - "Theme Design Tokens"
Cohesion: 0.01
Nodes (131): accent, accentSoft, AlalayTheme, answerHeight, answerIndent, avatar, avatarLg, background (+123 more)

### Community 3 - "Test Fakes"
Cohesion: 0.02
Nodes (105): alarmsOf, answerDocumentQuestion, applied, applySettings, authenticate, available, cancel, cancelDownload (+97 more)

### Community 4 - "Setup Controller"
Cohesion: 0.02
Nodes (105): _adjust, _announceStep, _applyTextSize, back, cancelEmergencySize, canFinish, canProceed, chooseLanguage (+97 more)

### Community 5 - "Basahin Controller"
Cohesion: 0.02
Nodes (86): acceptDateOffer, _active, ai, ask, askBySpeech, BasahinPhase, biggerText, call911 (+78 more)

### Community 6 - "Repository & Parser Tests"
Cohesion: 0.06
Nodes (28): ValidationException, consent, expectInvalid, main, invalidField, main, now, main (+20 more)

### Community 7 - "Lai Controller"
Cohesion: 0.03
Nodes (71): _add, ai, aiMissing, _answerLocal, _ask, askClearChat, _askDelete, _busy (+63 more)

### Community 8 - "Screen & Template Tests"
Cohesion: 0.06
Nodes (29): Reminder, AppDatabase, database, db, openTestDatabase, main, db, main (+21 more)

### Community 9 - "App Settings Model"
Cohesion: 0.03
Nodes (58): AppLanguage, AppThemeMode, autoSave, consentDate, consentVersion, copyWith, dbValue, defaultPitch (+50 more)

### Community 10 - "Setup Steps UI"
Cohesion: 0.04
Nodes (59): SetupController, SetupStep, build, didChangeAppLifecycleState, initState, _add, _again, build (+51 more)

### Community 11 - "Project Rules (CLAUDE.md)"
Cohesion: 0.06
Nodes (43): Alalay (voice-first memory assistant), alalay-acceptance-check skill, AlalayColors theme extension (context.colors), AlalayTheme design tokens (theme.dart), app.dart DI root (MultiProvider), AppConfig (Gemini model, timeouts, caps, promptVersion), AppRoutes (named routes + navigatorKey), Architectural debt (BasahinController, SetupController, notifyListeners) (+35 more)

### Community 12 - "Motion Widgets"
Cohesion: 0.06
Nodes (31): build, child, LightSurface, AnimatedReveal, build, child, show, build (+23 more)

### Community 13 - "AlalayApp"
Cohesion: 0.13
Nodes (24): AlalayApp, build, MemoryRepository, EdgeAiLocalLlmService, LocalLlmService, NullLocalLlmService, CallService, CameraService (+16 more)

### Community 14 - "Library Controller"
Cohesion: 0.04
Nodes (45): _afterUnlock, cancel, canRelock, canUseFingerprint, categoryOrder, _clock, confirm, delete (+37 more)

### Community 15 - "Basahin Screen Parts"
Cohesion: 0.06
Nodes (42): _Aiming, _askTyped, _Brackets, _c, child, _ControlTile, createState, _DarkTopBar (+34 more)

### Community 16 - "Paalala Controller"
Cohesion: 0.04
Nodes (42): answer, answeredAt, _clock, confirmNearestMedicine, _current, _dateEntries, _entries, exactAlarmsDenied (+34 more)

### Community 17 - "Profile Controller"
Cohesion: 0.04
Nodes (42): biggerText, cancelEmergencyText, cancelErase, confirmEmergencyText, confirmErase, _erase, EraseStep, _family (+34 more)

### Community 18 - "package:flutter/material.dart"
Cohesion: 0.06
Nodes (28): build, extra, FeatureRow, hint, icon, label, onPressed, primary (+20 more)

### Community 19 - "setup_controller_test.dart"
Cohesion: 0.09
Nodes (20): clock, database, family, feedback, goTo, lock, main, medicineReminders (+12 more)

### Community 20 - "Gemini REST Client"
Cohesion: 0.11
Nodes (17): _apiKey, baseUrl, _errorReason, fromUser, GeminiClient, GeminiTurn, generate, _http (+9 more)

### Community 21 - "Paalala & History Screens"
Cohesion: 0.06
Nodes (36): PaalalaController, build, createState, _Empty, initState, KasaysayanScreen, _KasaysayanScreenState, _tab (+28 more)

### Community 22 - "Sanayin Controller"
Cohesion: 0.05
Nodes (38): accept, answer, _asked, _builder, _clock, _current, dispose, dontRemember (+30 more)

### Community 23 - "App Bootstrap (main/app)"
Cohesion: 0.06
Nodes (19): ai, _AlalayMaterialApp, calls, camera, clock, database, feedback, gemini (+11 more)

### Community 24 - "Speech Service"
Cohesion: 0.05
Nodes (30): errorCode, finalWait, _finish, _finishWithLastWords, hasFilipinoLocale, hasText, init, languageUnavailable (+22 more)

### Community 25 - "ProfileController"
Cohesion: 0.07
Nodes (27): ProfileController, build, ComingSoonScreen, title, build, createState, initState, PamilyaScreen (+19 more)

### Community 26 - "Page Header"
Cohesion: 0.06
Nodes (33): bottom, build, caption, captionDot, centerTitle, child, color, filled (+25 more)

### Community 27 - "Gemini AI Service"
Cohesion: 0.09
Nodes (18): AiFailure, AiService, answerDocumentQuestion, extractIntent, failed, lastFailure, phraseEverydayReply, reachable (+10 more)

### Community 28 - "Settings Controller"
Cohesion: 0.05
Nodes (34): _apply, cancelModelDownload, dispose, _disposed, downloadModel, _feedback, _local, modelAvailable (+26 more)

### Community 29 - "Medicine Model"
Cohesion: 0.05
Nodes (35): accepted, active, addedBy, compareTo, copyWith, DailyTime, dbValue, durationDays (+27 more)

### Community 30 - "Date Parser"
Cohesion: 0.06
Nodes (34): _alas, _ambiguousMonths, _ampm, _build, _clock, date, DateMatch, dateTime (+26 more)

### Community 31 - "Reminder Model"
Cohesion: 0.06
Nodes (34): alarmId, attempts, confirm, _copy, copyWith, _dailyRule, dbValue, dueAt (+26 more)

### Community 32 - "Library & Memory Edit Screens"
Cohesion: 0.06
Nodes (30): LibraryController, build, c, categoryIcon, categoryLabel, createState, dispose, _Empty (+22 more)

### Community 33 - "State"
Cohesion: 0.15
Nodes (16): BasahinScreen, _BasahinScreenState, _SearchField, _SearchFieldState, _Frame, _FrameState, _OfflineModelRow, _OfflineModelRowState (+8 more)

### Community 34 - "sanayin_controller_test.dart"
Cohesion: 0.07
Nodes (23): PracticeRepository, ReminderRepository, addDueQuestion, addReminder, clock, database, home, main (+15 more)

### Community 35 - "Local LLM & Architecture Tests"
Cohesion: 0.11
Nodes (17): answer, cancelInstall, delay, dir, generate, goodSha, install, installedNow (+9 more)

### Community 36 - "App Routes"
Cohesion: 0.07
Nodes (16): AppRoutes, basahin, home, initialRoute, kasaysayan, memoryEdit, navigatorKey, onGenerateInitialRoutes (+8 more)

### Community 37 - "fade_on_change.dart"
Cohesion: 0.15
Nodes (10): build, child, _controller, createState, didUpdateWidget, dispose, FadeOnChange, _FadeOnChangeState (+2 more)

### Community 38 - "Notification Service"
Cohesion: 0.07
Nodes (19): _android, appointmentChannelId, cancel, canScheduleExact, init, launchReminderId, medicineChannelId, notificationTapBackground (+11 more)

### Community 39 - "family_repository.dart"
Cohesion: 0.08
Nodes (17): aiCallsToday, allLogsForExport, _clock, _database, _db, record, clear, _database (+9 more)

### Community 40 - "main_shell.dart"
Cohesion: 0.06
Nodes (27): HomeController, ShellController, build, FeaturesScreen, build, HomeScreen, _openBasahin, _openSanayin (+19 more)

### Community 41 - "Practice Item Model"
Cohesion: 0.07
Nodes (28): afterCorrect, afterWrong, answerKeywords, box, _copy, copyWith, dbValue, fromDb (+20 more)

### Community 42 - "Document Rules"
Cohesion: 0.07
Nodes (27): amount, _amountDueWords, AmountMatch, amounts, answerOffline, _checkupWords, classify, _clip (+19 more)

### Community 43 - "Lai Screen"
Cohesion: 0.07
Nodes (29): LaiController, _below, build, _c, controller, createState, dispose, enabled (+21 more)

### Community 44 - "Alalay Logo"
Cohesion: 0.07
Nodes (26): AlalayLogo, AlalayLogoTone, build, color, colorsFor, fontFamily, fullBox, letter (+18 more)

### Community 45 - "Sanayin Plan Docs"
Cohesion: 0.07
Nodes (26): Sanayin acceptance criteria, PinnedConfirm answer buttons commented out (known issue), Sanayin AI handoff, NotificationService, PracticeItem, PracticeLog, PracticeQuestionBuilder, PracticeRepository (+18 more)

### Community 46 - "pakinggan_controller_test.dart"
Cohesion: 0.09
Nodes (17): clock, controller, db, feedback, main, memories, permissions, speech (+9 more)

### Community 47 - "basahin_controller_test.dart"
Cohesion: 0.06
Nodes (28): bill, c, calls, camera, clock, database, family, feedback (+20 more)

### Community 48 - "Sanayin Screen"
Cohesion: 0.09
Nodes (24): SanayinController, _BottomActions, build, children, createState, _Cta, current, dispose (+16 more)

### Community 49 - "Test App Pump Helper"
Cohesion: 0.07
Nodes (23): FakeCalls, FakeCamera, FakeLock, FakeOcr, FakePermissions, calls, camera, d (+15 more)

### Community 50 - "TTS Service"
Cohesion: 0.08
Nodes (21): applySettings, end, _engine, englishFallbackTag, englishTag, filipinoTags, _guard, _injected (+13 more)

### Community 51 - "Parsed Intent Model"
Cohesion: 0.08
Nodes (24): AppScreen, category, content, copyWith, dateTime, dbValue, intent, IntentPath (+16 more)

### Community 52 - "Reminder Repository"
Cohesion: 0.08
Nodes (23): addResponse, allResponses, _clock, _database, _db, delete, forDay, forMemory (+15 more)

### Community 53 - "Camera Service"
Cohesion: 0.08
Nodes (18): _averageLuma, capture, close, _controller, isOpen, _lastSample, _measure, _measuring (+10 more)

### Community 54 - "Lai & Date Parser Tests"
Cohesion: 0.06
Nodes (27): ChatRepository, c, calls, cFamily, cFeedback, chat, clock, cPaalala (+19 more)

### Community 55 - "Pubspec Dependencies"
Cohesion: 0.08
Nodes (25): dependencies, camera, crypto, cupertino_icons, flutter_edge_ai, flutter_edge_ai_litertlm, flutter_local_notifications, flutter_secure_storage (+17 more)

### Community 56 - "Home Controller"
Cohesion: 0.08
Nodes (18): _clock, dispose, _disposed, greetingFor, load, _loaded, _medicines, nextPracticeAt (+10 more)

### Community 57 - "Pakinggan Controller"
Cohesion: 0.09
Nodes (18): clear, _clock, dispose, _disposed, _error, feedback, hasTranscript, _listening (+10 more)

### Community 58 - "family_repository.dart"
Cohesion: 0.18
Nodes (8): addMessage, _database, _db, deleteExpired, FamilyRepository, load, messages, save

### Community 59 - "Setup Screen"
Cohesion: 0.09
Nodes (19): _BottomBar, createState, current, dispose, _finish, forwardEnabled, forwardLabel, forwardLabelFor (+11 more)

### Community 60 - "Family Link Model"
Cohesion: 0.09
Nodes (19): copyWith, dbValue, familyConsentDate, FamilyLink, familyMayAddMedicine, familyPhone, FamilyShareItem, fromMap (+11 more)

### Community 61 - "Local LLM Service"
Cohesion: 0.11
Nodes (15): available, cancelDownload, cancelInstall, download, _engine, generate, install, installed (+7 more)

### Community 62 - "Memory Repository"
Cohesion: 0.09
Nodes (19): _categoryFilter, _database, _db, delete, findLatestByItem, findLatestByText, fuzzyScanLimit, getById (+11 more)

### Community 63 - "Launcher & Notification Icons"
Cohesion: 0.10
Nodes (21): Alalay Brand Mark (gold 'i' person glyph), Launcher Foreground Icon (hdpi), Monochrome Themed Launcher Icon (hdpi), ic_stat_alalai notification icon (hdpi), Launcher Foreground Icon (mdpi), Monochrome Themed Launcher Icon (mdpi), ic_stat_alalai notification icon (mdpi), Launcher Foreground Icon (xhdpi) (+13 more)

### Community 64 - "gemini_service.dart"
Cohesion: 0.12
Nodes (13): AiLogCallback, _alternating, answerDocumentQuestion, _classify, _client, _countCallsToday, DailyAiCountQuery, extractIntent (+5 more)

### Community 65 - "Lock Service"
Cohesion: 0.10
Nodes (13): _auth, authenticate, canUseFingerprint, checkPin, clearPin, hasPin, _local, _pinKey (+5 more)

### Community 66 - "Database Schema"
Cohesion: 0.09
Nodes (20): aiInteractions, allTables, chatMessages, _chatMessagesTable, _createTables, familyLink, familyMessages, medicines (+12 more)

### Community 67 - "render_test.dart"
Cohesion: 0.07
Nodes (20): controllerOf, database, main, boundary, bytes, _dark, database, flutterRoot (+12 more)

### Community 68 - "Alalay Icons Painter"
Cohesion: 0.08
Nodes (20): _BracketPainter, AlalayIcon, AlalayIconPainter, build, _cache, color, glyph, _glyphs (+12 more)

### Community 69 - "Memory Model"
Cohesion: 0.10
Nodes (19): active, category, content, copyWith, createdAt, dbValue, eventDate, fromDb (+11 more)

### Community 70 - "Lai Message Model"
Cohesion: 0.11
Nodes (17): at, copyWith, failed, fallback, fromMap, id, isUser, kind (+9 more)

### Community 71 - "Practice Repository"
Cohesion: 0.11
Nodes (15): addLog, allLogs, _builder, dailyLimit, _database, _db, dueItems, forSource (+7 more)

### Community 72 - "brand_icons_test.dart"
Cohesion: 0.05
Nodes (25): hi, la, lb, lo, main, _ratio, bytes, canvas (+17 more)

### Community 73 - "App Database (SQLCipher)"
Cohesion: 0.11
Nodes (11): close, createKey, DatabaseKeyStore, db, deleteKey, fileName, _keyName, openEncrypted (+3 more)

### Community 74 - "Spoken Reply Mixin"
Cohesion: 0.11
Nodes (13): _caption, dispose, _disposed, feedback, isSpeaking, repeatCaption, repeatSlower, _replay (+5 more)

### Community 75 - "Chat Bubbles"
Cohesion: 0.11
Nodes (16): below, build, color, DatePill, icon, label, LaiAvatar, LaiBubble (+8 more)

### Community 76 - "AI Interaction Model"
Cohesion: 0.11
Nodes (17): AiInteraction, AiPath, AiTask, copyWith, createdAt, fromMap, id, intent (+9 more)

### Community 77 - "paalala_controller_test.dart"
Cohesion: 0.08
Nodes (22): FeedbackService, FlutterTtsService, TtsService, c, clock, database, feedback, firstMedicine (+14 more)

### Community 78 - "Library & Profile Tests"
Cohesion: 0.06
Nodes (26): SettingsController, SettingsRepository, clock, database, family, feedback, library, lock (+18 more)

### Community 79 - "App Config"
Cohesion: 0.12
Nodes (15): aiConnectTimeout, aiTemperature, aiTimeout, AppConfig, chatContextTurns, chatHistoryLimit, consentVersion, dailyAiRequestCap (+7 more)

### Community 80 - "Gemini Prompts"
Cohesion: 0.12
Nodes (15): documentSchema, documentSystemInstruction, documentUserTurn, _enum, everydayReplyInstruction, history, IntentRequest, intentSchema (+7 more)

### Community 81 - "Family Message Model"
Cohesion: 0.12
Nodes (15): body, dbValue, FamilyMessage, FamilyMessageType, fromDb, fromMap, id, isExpired (+7 more)

### Community 82 - "Text Matcher"
Cohesion: 0.12
Nodes (16): _accents, allowedDistance, answerMatches, containsKeyword, levenshtein, lineCoverage, _min3, normalize (+8 more)

### Community 83 - "Edge AI Engine"
Cohesion: 0.12
Nodes (10): _cancel, cancelInstall, EdgeAiEngine, generate, init, install, isInstalled, uninstall (+2 more)

### Community 84 - "Pakinggan Screen"
Cohesion: 0.17
Nodes (12): BasahinController, PakingganController, SpokenReplyMixin, build, build, _controller, createState, dispose (+4 more)

### Community 85 - "Medicine Repository"
Cohesion: 0.12
Nodes (14): accept, activeOn, add, _clock, _database, _db, _deactivate, getById (+6 more)

### Community 86 - "Lock Gate"
Cohesion: 0.12
Nodes (15): build, _checking, child, children, createState, _erase, flat, _Key (+7 more)

### Community 87 - "PLAN Workflow Docs"
Cohesion: 0.14
Nodes (16): Document tiers S/M/L + data, Plan: feature-by-feature planning system, Gemini safety intents (medical_advice, urgent) were dropped, Brand+dark AI handoff, Brand+dark implementation steps 1-7, Lai chatbot acceptance criteria, CC-03 repeat-back before write, CC-05 medical advice refusal (+8 more)

### Community 88 - "VoidCallback"
Cohesion: 0.08
Nodes (19): BigActionButton, build, color, height, hint, icon, label, onPressed (+11 more)

### Community 89 - "Clock"
Cohesion: 0.47
Nodes (5): advance, Clock, FixedClock, _now, SystemClock

### Community 91 - "Practice Log Model"
Cohesion: 0.14
Nodes (12): askedAt, box, dbValue, fromDb, fromMap, id, practiceItemId, PracticeLog (+4 more)

### Community 92 - "Detected Date Model"
Cohesion: 0.14
Nodes (11): date, DateLabel, DetectedDate, hashCode, hasTime, label, offersReminder, operator (+3 more)

### Community 93 - "Scanned Document Model"
Cohesion: 0.14
Nodes (12): capturedAt, fullText, height, isEmpty, left, lines, _ordered, rowTolerance (+4 more)

### Community 94 - "Caption View"
Cohesion: 0.14
Nodes (13): build, CaptionView, compact, icon, label, onDark, onPressed, onRepeat (+5 more)

### Community 95 - "List Row"
Cohesion: 0.14
Nodes (13): build, divider, icon, label, ListRow, onTap, PillTone, semanticLabel (+5 more)

### Community 96 - "Online/Offline AI Fallback Plan"
Cohesion: 0.16
Nodes (13): AiService (abstract), BasahinController, LaiController, NullAiService, Online with offline fallback flow, SafetyRules (checked before AI), LaiController (offline fallback edit), LocalLlmService (abstract) (+5 more)

### Community 97 - "Launcher Icon Config"
Cohesion: 0.14
Nodes (14): flutter_launcher_icons, adaptive_icon_background, adaptive_icon_foreground, adaptive_icon_foreground_inset, android, image_path, ios, macos (+6 more)

### Community 98 - "Reminder Rows"
Cohesion: 0.17
Nodes (9): ReminderEntry, at, build, divider, entry, reminderIcon, reminderPill, ReminderRow (+1 more)

### Community 99 - "Reminder Response Model"
Cohesion: 0.15
Nodes (11): answer, answeredAt, dbValue, fromDb, fromMap, fromSpoken, id, ReminderAnswer (+3 more)

### Community 100 - "highlighted_text.dart"
Cohesion: 0.17
Nodes (11): build, createState, didUpdateWidget, HighlightedText, _HighlightedTextState, _keys, _line, lines (+3 more)

### Community 101 - "README Overview"
Cohesion: 0.18
Nodes (11): Alalay, mvc_imports_test architecture test, Basahin (read printed text aloud), SQLCipher encrypted database with Keystore key, GEMINI_API_KEY, Offline Gemma local model (LOCAL_MODEL_URL/SHA256/BYTES), Paalala (reminders), Sanayin (recall practice) (+3 more)

### Community 102 - "OCR Service"
Cohesion: 0.17
Nodes (7): deleteQuietly, dispose, _engine, measureFrame, readFile, _recognizer, toDocument

### Community 103 - "Validation & DbCodec"
Cohesion: 0.17
Nodes (10): DbCodec, dosePattern, emptyToNull, field, fromBool, fromDate, message, toBool (+2 more)

### Community 104 - "Local Questions & Calls"
Cohesion: 0.17
Nodes (6): emergencyNumber, openDialer, LocalQuestion, LocalQuestions, match, _tail

### Community 105 - "Camera Guidance"
Cohesion: 0.17
Nodes (10): brightness, CameraHint, darkThreshold, evaluate, FrameStats, GuidanceRules, lineCount, median (+2 more)

### Community 106 - "Practice Question Builder"
Cohesion: 0.14
Nodes (11): answerOf, build, itemLocationDays, keywords, _matcher, _monthsEn, noteDays, PracticeQuestion (+3 more)

### Community 107 - "Safety Rules"
Cohesion: 0.17
Nodes (9): _accents, check, isMedical, isUrgent, _medical, normalize, _re, SafetyVerdict (+1 more)

### Community 108 - "Scam Detector"
Cohesion: 0.17
Nodes (10): check, indicators, isScam, _pinOrOtp, _prizeClaim, safe, ScamCheckResult, ScamDetector (+2 more)

### Community 109 - "List Card"
Cohesion: 0.10
Nodes (19): AlalayGlyph, build, hint, HomeActionCard, icon, label, onPressed, soft (+11 more)

### Community 110 - "Document Answer Model"
Cohesion: 0.18
Nodes (9): AiDocumentAnswer, answer, copyWith, dates, found, fromMap, quotedLine, toMap (+1 more)

### Community 111 - "gemini_service_test.dart"
Cohesion: 0.18
Nodes (5): ai, callsToday, client, main, now

### Community 112 - "Lai AI Layer Plan"
Cohesion: 0.18
Nodes (9): Lai and AI layer architecture, AiInteractionRepository, GeminiAiService, Name masking as PANGALAN before AI calls, Gemini REST generateContent API contract, HttpGeminiClient, LocalQuestions, NameMask (+1 more)

### Community 113 - "Paalala Notification Plan"
Cohesion: 0.18
Nodes (10): FakeNotifications, NotificationService / FlutterNotificationService, PaalalaController, PaalalaScreen, Reminder model state machine, ReminderRepository.recordAnswer transaction, Notification-tap routing via navigatorKey (warm and cold), alarmId = notification_id*10 + attempt (+2 more)

### Community 114 - "Pakinggan & Scam Shield Plan"
Cohesion: 0.20
Nodes (10): PakingganController, Pakinggan implementation plan, PakingganScreen, CH-13 continuous captioning requirement, I-save ito conversation note save, Pakinggan (Caption Mode), Scam Shield acceptance criteria, Scam Shield AI handoff (+2 more)

### Community 115 - "Shell Controller"
Cohesion: 0.20
Nodes (6): AppTab, index, select, selectIndex, _tab, tabFor

### Community 116 - "Name Mask"
Cohesion: 0.20
Nodes (7): mask, NameMask, _names, _titles, _token, unmask, unmaskOrNull

### Community 117 - "Pill Segments"
Cohesion: 0.20
Nodes (7): build, children, labels, onSelected, PillSegments, selected, semanticLabels

### Community 118 - "dart:io"
Cohesion: 0.18
Nodes (7): dartFiles, expectNone, importsFrom, main, sqfliteImport, widgetImports, main

### Community 119 - "Brand & Dark Mode Plan"
Cohesion: 0.20
Nodes (9): Launcher icon change (flutter_launcher_icons), R4 contrast >= 7:1 (NF-05), Brand+dark acceptance criteria R1-R7, AlalayColors ThemeExtension, AlalayLogo / AlalayLogoPainter, LightSurface widget, Brand logo + Light/Dark design copy PRD, UI audit findings (12 items, P0-P3) (+1 more)

### Community 120 - "Gemini Key Hardening"
Cohesion: 0.20
Nodes (6): Lai phone check with a real key, Lai AI handoff (built, phone check pending), AiJsonValidator, Offline Lai AI handoff, Offline Lai implementation plan (phases 0-4), Phase 0 spike: plugin, minSdk, build, phone check

### Community 121 - "Paalala Acceptance"
Cohesion: 0.20
Nodes (8): Paalala acceptance criteria (PA-01 to PA-09), Real-phone verification (reboot, swiped away, full-screen revoked), settings date_reminder_evening/morning columns (schema v3), BasahinController.acceptDateOffer creates reminder pair, Evening-before and morning-of date reminders (PA-07), Paalala confirm-only reminders feature, Repeat every 10 min up to 3 then missed (PA-05), 7-day rolling medicine reminder window (FR-2)

### Community 122 - "Feedback Service"
Cohesion: 0.22
Nodes (5): enabled, FeedbackPattern, _hasVibrator, timings, vibrate

### Community 123 - "Chat History Data Plan"
Cohesion: 0.22
Nodes (7): chat_messages table (schema v7), ChatRepository, Dose blanking via LaiMessage.safe, LaiMessage model, Lai chatbot feature (voice save/recall/remind/answer), Online/offline chat addendum (2026-12-02), CH-11 urgent words show call and 911 buttons

### Community 124 - "Dev Dependencies"
Cohesion: 0.22
Nodes (9): dev_dependencies, flutter_launcher_icons, flutter_lints, flutter_test, integration_test, mocktail, sqflite_common_ffi, sdk (+1 more)

### Community 125 - "offline_intent_parser.dart"
Cohesion: 0.13
Nodes (13): _article, _blankToNull, _clean, _dates, _isGenericMedicine, _lockWords, parse, _reminderTitle (+5 more)

### Community 126 - "Null Local LLM"
Cohesion: 0.25
Nodes (6): available, cancelDownload, download, installed, remove, reply

### Community 127 - "Logger"
Cohesion: 0.25
Nodes (5): AppLogger, error, info, _log, warn

### Community 128 - "AI JSON Validator"
Cohesion: 0.25
Nodes (5): AiJsonValidator, cleanJson, document, intent, reply

### Community 129 - "permission_service.dart"
Cohesion: 0.18
Nodes (6): _handler, _map, openSettings, request, status, _system

### Community 130 - "Offline Lai Acceptance"
Cohesion: 0.29
Nodes (6): Offline Lai acceptance criteria (FR-1 to FR-5), FR-3 checksum mismatch deletes model, FR-5 local model timeout fallback, Gemma 3 1B IT litertlm model, Group-hosted model with SHA-256 check, Offline Lai (on-device AI) feature

### Community 131 - "Pubspec Metadata"
Cohesion: 0.29
Nodes (6): description, environment, sdk, name, publish_to, version

### Community 132 - "Pubspec Fonts & Assets"
Cohesion: 0.29
Nodes (7): flutter, fonts, uses-material-design, asset, family, fonts, weight

### Community 134 - "Analysis Options"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 136 - "Lai Online Fixes"
Cohesion: 0.33
Nodes (5): AiService.lastFailure / AiFailure, Fix: Lai showed Offline with internet, Fix: Lai said Pakiulit po with internet, R8 -dontwarn rules for ML Kit recognizers, SpeechToTextService ends turn on done with 2.5s fallback

### Community 137 - "Paalala Handoff"
Cohesion: 0.33
Nodes (6): Known issue: PinnedConfirm answer buttons commented out, Paalala AI handoff (built, check pending), Time-zone change limit: stored instant retained, answer(ReminderAnswer) flow, Paalala implementation plan (7 phases), PaalalaController.sync() reconcile and reschedule

### Community 138 - "MCP Config"
Cohesion: 0.50
Nodes (3): npx, playwright, @playwright/mcp

### Community 140 - "Edge AI Engine Plan"
Cohesion: 0.50
Nodes (3): EdgeAiLocalLlmService, flutter_edge_ai LiteRT-LM engine, LocalEngine interface wrapping plugin

### Community 141 - "Pakinggan Handoff"
Cohesion: 0.50
Nodes (4): Pakinggan caption mode acceptance (CH-13), PakingganController, PakingganScreen, Pakinggan AI handoff (built, check pending)

### Community 145 - "AI Adapter Masking Plan"
Cohesion: 0.67
Nodes (3): Gemini adapter owns masking, online switch, quote check, DocumentRules.quotesDocument (70% word match), Follow-up: wrong number in quote still passes

### Community 146 - "Basahin Scam Plan"
Cohesion: 0.67
Nodes (3): BasahinController, BasahinScreen, ScamDetector

### Community 163 - "confirm_card.dart"
Cohesion: 0.20
Nodes (9): _AnswerButtons, build, ConfirmCard, indent, onNo, onYes, PinnedConfirm, question (+1 more)

### Community 164 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.07
Nodes (17): main, main, now, main, now, main, main, now (+9 more)

### Community 165 - "gemini_client_test.dart"
Cohesion: 0.17
Nodes (8): GeminiHttpException, client, main, reply, seen, seenBody, server, status

### Community 166 - "synonyms.dart"
Cohesion: 0.33
Nodes (5): canonicalize, groups, _matcher, _toCanonical, variantsOf

### Community 169 - "2026-12-06 · Setup: PIN step, text sizes, "Magpatuloy" (tier S)"
Cohesion: 0.40
Nodes (4): 2026-12-06 · Setup: PIN step, text sizes, "Magpatuloy" (tier S), Open, Verified, What changed and why (from the user's phone check)

### Community 174 - "main.dart"
Cohesion: 0.15
Nodes (4): main, open, _routeReminderTaps, main

## Ambiguous Edges - Review These
- `Alalay Brand Mark (gold 'i' person glyph)` → `Monochrome Themed Launcher Icon (hdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-hdpi/ic_launcher_monochrome.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `ic_stat_alalai notification icon (hdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-hdpi/ic_stat_alalai.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `Monochrome Themed Launcher Icon (mdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-mdpi/ic_launcher_monochrome.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `ic_stat_alalai notification icon (mdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-mdpi/ic_stat_alalai.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `Monochrome Themed Launcher Icon (xhdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-xhdpi/ic_launcher_monochrome.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `ic_stat_alalai notification icon (xhdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-xhdpi/ic_stat_alalai.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `Monochrome Themed Launcher Icon (xxhdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-xxhdpi/ic_launcher_monochrome.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `ic_stat_alalai notification icon (xxhdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-xxhdpi/ic_stat_alalai.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `Monochrome Themed Launcher Icon (xxxhdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-xxxhdpi/ic_launcher_monochrome.png · relation: implements
- `Alalay Brand Mark (gold 'i' person glyph)` → `ic_stat_alalai notification icon (xxxhdpi)`  [AMBIGUOUS]
  android/app/src/main/res/drawable-xxxhdpi/ic_stat_alalai.png · relation: implements

## Knowledge Gaps
- **2977 isolated node(s):** `StringsFil`, `appName`, `assistantName`, `appVersion`, `tabHome` (+2972 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 3245 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **20 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `SettingsController` connect `Library & Profile Tests` to `Setup Controller`, `Basahin Controller`, `Lai Controller`, `Screen & Template Tests`, `AlalayApp`, `Library Controller`, `Paalala Controller`, `Profile Controller`, `setup_controller_test.dart`, `Sanayin Controller`, `App Bootstrap (main/app)`, `ProfileController`, `Gemini AI Service`, `Settings Controller`, `State`, `sanayin_controller_test.dart`, `main_shell.dart`, `basahin_controller_test.dart`, `Lai & Date Parser Tests`, `Pakinggan Screen`?**
  _High betweenness centrality (0.025) - this node is a cross-community bridge._
- **What connects `StringsFil`, `appName`, `assistantName` to the rest of the system?**
  _2977 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `UI Strings (StringsFil)` be split into smaller, more focused modules?**
  _Cohesion score 0.004901960784313725 - nodes in this community are weakly interconnected._
- **Why does `AppDatabase` connect `Screen & Template Tests` to `sanayin_controller_test.dart`, `render_test.dart`, `Repository & Parser Tests`, `family_repository.dart`, `Practice Repository`, `App Database (SQLCipher)`, `AlalayApp`, `Library & Profile Tests`, `basahin_controller_test.dart`, `paalala_controller_test.dart`, `pakinggan_controller_test.dart`, `setup_controller_test.dart`, `Reminder Repository`, `Medicine Repository`, `Lai & Date Parser Tests`, `App Bootstrap (main/app)`, `family_repository.dart`, `Memory Repository`?**
  _High betweenness centrality (0.024) - this node is a cross-community bridge._
- **Should `Spoken Replies (ReplyTemplates)` be split into smaller, more focused modules?**
  _Cohesion score 0.014492753623188406 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Alalay Brand Mark (gold 'i' person glyph)` and `Monochrome Themed Launcher Icon (hdpi)`?**
  _Edge tagged AMBIGUOUS (relation: implements) - confidence is low._
- **What is the exact relationship between `Alalay Brand Mark (gold 'i' person glyph)` and `ic_stat_alalai notification icon (hdpi)`?**
  _Edge tagged AMBIGUOUS (relation: implements) - confidence is low._