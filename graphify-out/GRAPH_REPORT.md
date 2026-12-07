# Graph Report - Alalay  (2026-12-07)

## Corpus Check
- 275 files · ~151,664 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 22 file(s) not represented in the graph (top: .xml 13, (none) 5, .properties 2)

## Summary
- 4362 nodes · 6420 edges · 188 communities (164 shown, 24 thin omitted)
- Extraction: 99% EXTRACTED · 1% INFERRED · 0% AMBIGUOUS · INFERRED: 40 edges (avg confidence: 0.84)
- Token cost: 739,573 input · 0 output

## Graph Freshness
- Built from commit: `82f7ec04`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- UI Strings (StringsFil)
- Theme Tokens (AlalayTheme)
- Spoken Replies (ReplyTemplates)
- Setup Controller
- Test Fakes
- Basahin Controller
- Lai and Paalala Controllers
- big_action_button.dart
- AppSettings Model
- Basahin and Confirm Widgets
- setup_task_controller.dart
- render_test.dart
- Profile Controller
- Architecture template (tier L)
- Library Controller
- package:flutter_test/flutter_test.dart
- Paalala Controller
- App DI Root (app.dart, main.dart)
- String?
- Paalala and Kasaysayan Screens
- Sanayin and Settings Controller Logic
- labeled_field.dart
- Speech Service
- Page Header Widgets
- setup_task_controller_test.dart
- Settings Controller
- Medicine Model
- gemini_service.dart
- Date Parser
- library_screen.dart
- alalay_icons.dart
- Reminder Model
- lai_controller_test.dart
- render_test.dart
- pill_segments.dart
- App Routes
- basahin_controller_test.dart
- package:alalay/services/database/app_database.dart
- Practice Item Model
- Document Rules
- Lai Screen
- Alalay Logo Widget
- Sanayin Feature Plan
- paalala_controller_test.dart
- home_controller_test.dart
- Notification Service
- Sanayin Screen
- TTS Service
- Parsed Intent Model
- Reminder Repository
- Camera Service
- Runtime Dependencies
- Home Controller
- pump_app.dart
- Pakinggan Controller
- chat_bubbles.dart
- Family Link Model
- Local LLM Service
- GeminiAiService / HttpGeminiClient (REST)
- Local LLM Tests
- Brand and Launcher Icons
- Database Schema
- ../../utils/strings_fil.dart
- Memory Model
- VoidCallback
- AlalayGlyph
- settings_screen.dart
- Gemini HTTP Client
- ../../../utils/strings_fil.dart
- Lai Message Model
- Practice Repository
- brand_icons_test.dart
- main_shell.dart
- Spoken Reply Mixin
- caption_view.dart
- AI Interaction Model
- Shell Controller and Logger
- paalala_controller_test.dart
- PLAN Workflow and Tiers
- App Config
- Gemini Prompts
- Text Matcher
- gemini_service.dart
- app_database.dart
- Family Message Model
- Medicine Repository
- Lock Gate Widget
- PLAN README (feature index and workflow)
- list_row.dart
- UI redesign v2
- ../../../models/app_settings.dart
- task_bodies.dart
- State
- Android MainActivity
- Practice Log Model
- Detected Date Model
- Scanned Document Model
- setup_controller_test.dart
- list_card.dart
- AI Fallback Controllers
- Launcher Icon Config
- Edge AI Engine
- settings_screen.dart
- Reminder Response Model
- Safety Rules
- highlighted_text.dart
- Alalay Project Overview
- reminder_rows.dart
- Validation and DbCodec
- practice_question_builder.dart
- Scam Detector
- main.dart
- Text size presets 1.0/1.2/1.4 + 2.0 emergency (nearestPreset)
- paalala_controller_test.dart
- validation_exception.dart
- Permission Service
- theme_contrast_test.dart
- package:flutter/material.dart
- package:alalay/config/theme.dart
- home_screen.dart
- Lai chatbot acceptance criteria
- name_mask.dart
- package:alalay/config/theme.dart
- Brand and Dark Mode Plan
- Lai and Offline AI Decisions
- Date Reminders Plan
- motion_test.dart
- lock_service_test.dart
- Lai implementation plan (6 phases)
- Lai Chat Feature Plan
- SettingsController (model state)
- package:flutter/foundation.dart
- package:flutter/material.dart
- Setup split: implementation plan
- setup_screen.dart
- Data model template
- AI handoff template
- static const String
- Offline Lai Plan
- pubspec.yaml
- Fonts and Assets
- camera_guidance.dart
- Analysis Options
- ReplyTemplates (all spoken TTS strings)
- gemini_service_test.dart
- Lai Online/Offline Fixes
- Lai Acceptance Criteria
- Paalala Handoff and Sync
- Setup split: AI handoff
- String?
- Playwright MCP Config
- Edge AI Engine Plan
- Pakinggan Handoff
- AlalayColors Extension
- Test Tags Config
- gemini_service.dart
- Basahin Quote Matching
- Basahin Scam Integration
- gemini_client_test.dart
- Theme Context Extension
- CI and Auto-merge
- Secrets Example Fix
- Web Notification Guard
- Brand and Dark Handoff
- Theme Mode Setting
- UI Redesign Reference
- flutter
- Architectural debt (Basahin/Setup controllers, setup_steps.dart)
- graphify usage rules
- Plan: create CLAUDE.md
- AlalayIcon Glyphs
- Setup split: acceptance criteria
- lock_service_test.dart
- 2026-12-07 · Three text sizes (tier S)
- dart:io
- Gemini REST (HttpGeminiClient + GeminiAiService)
- synonyms.dart
- bool get
- List
- ../../../models/app_settings.dart
- Clock
- LocalLlmService
- AppPermission
- DailyTime

## God Nodes (most connected - your core abstractions)
1. `AppDatabase` - 38 edges
2. `AlalayApp` - 31 edges
3. `SettingsController` - 31 edges
4. `build` - 29 edges
5. `SetupController` - 26 edges
6. `PaalalaController` - 24 edges
7. `SetupTaskController` - 24 edges
8. `dependencies` - 23 edges
9. `Alalay Brand Mark (gold 'i' person glyph)` - 20 edges
10. `HomeController` - 18 edges

## Surprising Connections (you probably didn't know these)
- `Feature checklist (9 steps)` --semantically_similar_to--> `9-step feature workflow`  [INFERRED] [semantically similar]
  CLAUDE.md → PLAN/README.md
- `Phase layer order (model -> repository -> service -> controller -> view -> wiring)` --semantically_similar_to--> `Feature checklist (9 steps)`  [INFERRED] [semantically similar]
  PLAN/_templates/IMPLEMENTATION_PLAN.md → CLAUDE.md
- `main` --references--> `SetupController`  [EXTRACTED]
  test/views/setup_screen_test.dart → lib/controllers/setup_controller.dart
- `Validation commands (format, analyze, test, check_replies)` --references--> `mvc_imports_test.dart (architecture test)`  [INFERRED]
  PLAN/_templates/AI_HANDOFF.md → CLAUDE.md
- `Feature: Alalay Chatbot (lai)` --conceptually_related_to--> `Gemini REST (HttpGeminiClient + GeminiAiService)`  [INFERRED]
  PLAN/README.md → CLAUDE.md

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Brand and dark theme system** — plan_brand_dark_architecture_alalay_colors, plan_brand_dark_architecture_alalay_logo, plan_brand_dark_architecture_alalay_icon, plan_brand_dark_architecture_light_surface, plan_brand_dark_architecture_theme_mode_setting [EXTRACTED 1.00]
- **Centralised UI/spoken text and tokens** — claude_stringsfil, claude_replytemplates, claude_alalaytheme, claude_alalaycolors [EXTRACTED 1.00]
- **AiService implementations and consumers** — plan_lai_architecture_aiservice, plan_lai_architecture_geminiaiservice, plan_lai_architecture_nullaiservice [EXTRACTED 1.00]
- **LocalLlmService implementations** — plan_offline_lai_architecture_locallmservice, plan_offline_lai_architecture_edgeailocalllmservice, plan_offline_lai_architecture_nullllmservice, plan_offline_lai_implementation_plan_fakelocalllm [EXTRACTED 1.00]
- **Paalala alert to answer flow** — plan_paalala_architecture_notificationservice, plan_paalala_architecture_paalalacontroller, plan_paalala_architecture_paalalascreen, plan_paalala_architecture_reminderrepository [EXTRACTED 1.00]
- **Emergency text size confirmation flow** — plan_2026_12_06_setup_phone_and_text_sizes_text_size_presets, claude_emergency_text_size, claude_confirmcard, plan_2026_12_06_setup_phone_and_text_sizes_largest_text_confirm [EXTRACTED 1.00]
- **PLAN document system** — plan_readme_document_tiers, plan_readme_document_purposes, plan_readme_templates, plan_readme_workflow, plan_readme_conventions [EXTRACTED 1.00]
- **Alalay core voice features** — readme_basahin, readme_usapan, readme_paalala, readme_sanayin [EXTRACTED 1.00]
- **Sanayin session flow** — plan_sanayin_architecture_sanayincontroller, plan_sanayin_architecture_practicerepository, plan_sanayin_architecture_practicequestionbuilder, plan_sanayin_architecture_textmatcher [EXTRACTED 1.00]
- **Scam shield pre-read flow** — plan_scam_shield_implementation_plan_scamdetector, plan_scam_shield_implementation_plan_basahincontroller, plan_scam_shield_implementation_plan_basahinscreen [EXTRACTED 1.00]

## Communities (188 total, 24 thin omitted)

### Community 0 - "UI Strings (StringsFil)"
Cohesion: 0.00
Nodes (423): addedByFamily, addedBySenior, addMedicine, addTime, alertAppointment, alertBill, alertCustom, alertFootnote (+415 more)

### Community 1 - "Theme Tokens (AlalayTheme)"
Cohesion: 0.01
Nodes (143): accent, accentSoft, AlalayTheme, answerHeight, answerIndent, avatar, avatarLg, background (+135 more)

### Community 2 - "Spoken Replies (ReplyTemplates)"
Cohesion: 0.01
Nodes (140): aiBusy, aiFailed, aiKeyProblem, aiNotConfigured, aiSlow, alertQuestion, alertTitle, askNotFoundOffline (+132 more)

### Community 3 - "Setup Controller"
Cohesion: 0.03
Nodes (73): _adjust, _announceStep, back, canFinish, canProceed, chooseLanguage, choosePitchPreset, chooseRatePreset (+65 more)

### Community 4 - "Test Fakes"
Cohesion: 0.02
Nodes (107): alarmsOf, answerDocumentQuestion, applied, applySettings, authenticate, available, cancel, cancelDownload (+99 more)

### Community 5 - "Basahin Controller"
Cohesion: 0.02
Nodes (86): acceptDateOffer, _active, ai, ask, askBySpeech, BasahinPhase, biggerText, call911 (+78 more)

### Community 6 - "Lai and Paalala Controllers"
Cohesion: 0.03
Nodes (72): _add, ai, aiMissing, _answerLocal, _ask, askClearChat, _askDelete, _busy (+64 more)

### Community 7 - "big_action_button.dart"
Cohesion: 0.13
Nodes (12): BigActionButton, build, color, height, hint, icon, label, onPressed (+4 more)

### Community 8 - "AppSettings Model"
Cohesion: 0.03
Nodes (60): AppLanguage, AppThemeMode, autoSave, consentDate, consentVersion, copyWith, dbValue, defaultPitch (+52 more)

### Community 9 - "Basahin and Confirm Widgets"
Cohesion: 0.05
Nodes (50): _Aiming, _askTyped, _Brackets, _c, child, _ControlTile, createState, _DarkTopBar (+42 more)

### Community 10 - "setup_task_controller.dart"
Cohesion: 0.03
Nodes (56): _active, _clock, close, confirmMedicine, dispose, _done, doneCount, _family (+48 more)

### Community 11 - "render_test.dart"
Cohesion: 0.06
Nodes (25): Reminder, main, main, main, main, now, salamin, sentences (+17 more)

### Community 12 - "Profile Controller"
Cohesion: 0.04
Nodes (40): biggerText, cancelErase, confirmErase, _erase, EraseStep, _family, fasterVoice, feedback (+32 more)

### Community 13 - "Architecture template (tier L)"
Cohesion: 0.06
Nodes (28): ValidationException, consent, expectInvalid, main, invalidField, main, now, main (+20 more)

### Community 14 - "Library Controller"
Cohesion: 0.04
Nodes (45): _afterUnlock, cancel, canRelock, canUseFingerprint, categoryOrder, _clock, confirm, delete (+37 more)

### Community 15 - "package:flutter_test/flutter_test.dart"
Cohesion: 0.08
Nodes (15): main, now, main, now, main, now, parse, parser (+7 more)

### Community 16 - "Paalala Controller"
Cohesion: 0.04
Nodes (43): answer, answeredAt, _clock, confirmNearestMedicine, _current, _dateEntries, _entries, exactAlarmsDenied (+35 more)

### Community 17 - "App DI Root (app.dart, main.dart)"
Cohesion: 0.06
Nodes (43): ai, AlalayApp, _AlalayMaterialApp, build, calls, camera, clock, database (+35 more)

### Community 18 - "String?"
Cohesion: 0.07
Nodes (29): build, child, LightSurface, AnimatedReveal, build, child, show, build (+21 more)

### Community 19 - "Paalala and Kasaysayan Screens"
Cohesion: 0.06
Nodes (37): PaalalaController, build, createState, _Empty, initState, KasaysayanScreen, _KasaysayanScreenState, _tab (+29 more)

### Community 20 - "Sanayin and Settings Controller Logic"
Cohesion: 0.05
Nodes (38): accept, answer, _asked, _builder, _clock, _current, dispose, dontRemember (+30 more)

### Community 21 - "labeled_field.dart"
Cohesion: 0.10
Nodes (16): autofocus, build, controller, errorText, helperText, hintText, keyboardType, label (+8 more)

### Community 22 - "Speech Service"
Cohesion: 0.05
Nodes (32): errorCode, finalWait, _finish, _finishWithLastWords, hasFilipinoLocale, hasText, init, languageUnavailable (+24 more)

### Community 23 - "Page Header Widgets"
Cohesion: 0.05
Nodes (35): bottom, build, caption, captionDot, centerTitle, child, color, filled (+27 more)

### Community 24 - "setup_task_controller_test.dart"
Cohesion: 0.07
Nodes (28): FlutterTtsService, TtsService, controller, database, feedback, main, repository, tts (+20 more)

### Community 25 - "Settings Controller"
Cohesion: 0.05
Nodes (34): _apply, cancelModelDownload, dispose, _disposed, downloadModel, _feedback, _local, modelAvailable (+26 more)

### Community 26 - "Medicine Model"
Cohesion: 0.06
Nodes (33): accepted, active, addedBy, compareTo, copyWith, dbValue, durationDays, endDate (+25 more)

### Community 27 - "gemini_service.dart"
Cohesion: 0.09
Nodes (18): SettingsController, database, c, clock, database, feedback, info, items (+10 more)

### Community 28 - "Date Parser"
Cohesion: 0.06
Nodes (34): _alas, _ambiguousMonths, _ampm, _build, _clock, date, DateMatch, dateTime (+26 more)

### Community 29 - "library_screen.dart"
Cohesion: 0.06
Nodes (28): Medicine, build, c, categoryIcon, categoryLabel, createState, dispose, _Empty (+20 more)

### Community 30 - "alalay_icons.dart"
Cohesion: 0.10
Nodes (16): _BracketPainter, AlalayIcon, AlalayIconPainter, build, _cache, color, glyph, _glyphs (+8 more)

### Community 31 - "Reminder Model"
Cohesion: 0.06
Nodes (34): alarmId, attempts, confirm, _copy, copyWith, _dailyRule, dbValue, dueAt (+26 more)

### Community 32 - "lai_controller_test.dart"
Cohesion: 0.06
Nodes (26): c, calls, cFamily, cFeedback, chat, clock, cPaalala, cPermissions (+18 more)

### Community 33 - "render_test.dart"
Cohesion: 0.07
Nodes (21): controllerOf, database, grantRequired, main, boundary, bytes, _dark, database (+13 more)

### Community 34 - "pill_segments.dart"
Cohesion: 0.10
Nodes (16): build, child, children, label, labels, _measure, onSelected, onTap (+8 more)

### Community 35 - "App Routes"
Cohesion: 0.06
Nodes (17): AppRoutes, basahin, home, initialRoute, kasaysayan, memoryEdit, navigatorKey, onGenerateInitialRoutes (+9 more)

### Community 36 - "basahin_controller_test.dart"
Cohesion: 0.07
Nodes (23): bill, c, calls, camera, clock, database, family, feedback (+15 more)

### Community 37 - "package:alalay/services/database/app_database.dart"
Cohesion: 0.12
Nodes (9): db, openTestDatabase, at, chat, database, main, msg, dir (+1 more)

### Community 38 - "Practice Item Model"
Cohesion: 0.07
Nodes (28): afterCorrect, afterWrong, answerKeywords, box, _copy, copyWith, dbValue, fromDb (+20 more)

### Community 39 - "Document Rules"
Cohesion: 0.07
Nodes (27): amount, _amountDueWords, AmountMatch, amounts, answerOffline, _checkupWords, classify, _clip (+19 more)

### Community 40 - "Lai Screen"
Cohesion: 0.07
Nodes (25): _below, _c, controller, createState, dispose, enabled, _entries, filled (+17 more)

### Community 41 - "Alalay Logo Widget"
Cohesion: 0.07
Nodes (26): AlalayLogo, AlalayLogoTone, build, color, colorsFor, fontFamily, fullBox, letter (+18 more)

### Community 42 - "Sanayin Feature Plan"
Cohesion: 0.07
Nodes (26): Sanayin acceptance criteria, PinnedConfirm answer buttons commented out (known issue), Sanayin AI handoff, NotificationService, PracticeItem, PracticeLog, PracticeQuestionBuilder, PracticeRepository (+18 more)

### Community 43 - "paalala_controller_test.dart"
Cohesion: 0.05
Nodes (35): clock, database, family, feedback, library, lock, main, memories (+27 more)

### Community 44 - "home_controller_test.dart"
Cohesion: 0.07
Nodes (18): addDueQuestion, addReminder, clock, database, home, main, practice, reminders (+10 more)

### Community 45 - "Notification Service"
Cohesion: 0.07
Nodes (19): _android, appointmentChannelId, cancel, canScheduleExact, init, launchReminderId, medicineChannelId, notificationTapBackground (+11 more)

### Community 46 - "Sanayin Screen"
Cohesion: 0.09
Nodes (24): SanayinController, HomeScreen, _BottomActions, build, children, createState, _Cta, current (+16 more)

### Community 47 - "TTS Service"
Cohesion: 0.08
Nodes (21): applySettings, end, _engine, englishFallbackTag, englishTag, filipinoTags, _guard, _injected (+13 more)

### Community 48 - "Parsed Intent Model"
Cohesion: 0.08
Nodes (24): AppScreen, category, content, copyWith, dateTime, dbValue, intent, IntentPath (+16 more)

### Community 49 - "Reminder Repository"
Cohesion: 0.08
Nodes (21): _clock, _database, _db, delete, forDay, forMemory, getById, history (+13 more)

### Community 50 - "Camera Service"
Cohesion: 0.08
Nodes (18): _averageLuma, capture, close, _controller, isOpen, _lastSample, _measure, _measuring (+10 more)

### Community 51 - "Runtime Dependencies"
Cohesion: 0.09
Nodes (22): dependencies, camera, crypto, flutter_edge_ai, flutter_edge_ai_litertlm, flutter_local_notifications, flutter_secure_storage, flutter_timezone (+14 more)

### Community 52 - "Home Controller"
Cohesion: 0.08
Nodes (18): _clock, dispose, _disposed, greetingFor, load, _loaded, _medicines, nextPracticeAt (+10 more)

### Community 53 - "pump_app.dart"
Cohesion: 0.08
Nodes (21): FakeCalls, FakeCamera, FakeOcr, calls, camera, d, feedback, lock (+13 more)

### Community 54 - "Pakinggan Controller"
Cohesion: 0.08
Nodes (19): clear, _clock, deriveTopicLabel, dispose, _disposed, _error, feedback, hasTranscript (+11 more)

### Community 55 - "chat_bubbles.dart"
Cohesion: 0.11
Nodes (16): below, build, color, DatePill, icon, label, LaiAvatar, LaiBubble (+8 more)

### Community 56 - "Family Link Model"
Cohesion: 0.09
Nodes (19): copyWith, dbValue, familyConsentDate, FamilyLink, familyMayAddMedicine, familyPhone, FamilyShareItem, fromMap (+11 more)

### Community 57 - "Local LLM Service"
Cohesion: 0.11
Nodes (15): available, cancelDownload, cancelInstall, download, _engine, generate, install, installed (+7 more)

### Community 58 - "GeminiAiService / HttpGeminiClient (REST)"
Cohesion: 0.09
Nodes (19): _categoryFilter, _database, _db, delete, findLatestByItem, findLatestByText, fuzzyScanLimit, getById (+11 more)

### Community 59 - "Local LLM Tests"
Cohesion: 0.11
Nodes (17): answer, cancelInstall, delay, dir, generate, goodSha, install, installedNow (+9 more)

### Community 60 - "Brand and Launcher Icons"
Cohesion: 0.10
Nodes (21): Alalay Brand Mark (gold 'i' person glyph), Launcher Foreground Icon (hdpi), Monochrome Themed Launcher Icon (hdpi), ic_stat_alalai notification icon (hdpi), Launcher Foreground Icon (mdpi), Monochrome Themed Launcher Icon (mdpi), ic_stat_alalai notification icon (mdpi), Launcher Foreground Icon (xhdpi) (+13 more)

### Community 61 - "Database Schema"
Cohesion: 0.07
Nodes (26): aiInteractions, allTables, chatMessages, _chatMessagesTable, _createTables, familyLink, familyMessages, medicines (+18 more)

### Community 62 - "../../utils/strings_fil.dart"
Cohesion: 0.12
Nodes (13): build, child, label, onTap, plainStyle, SavedRow, selected, semanticLabel (+5 more)

### Community 63 - "Memory Model"
Cohesion: 0.10
Nodes (19): active, category, content, copyWith, createdAt, dbValue, eventDate, fromDb (+11 more)

### Community 64 - "VoidCallback"
Cohesion: 0.20
Nodes (9): build, fitsHalf, hint, HomeActionCard, icon, label, onPressed, soft (+1 more)

### Community 65 - "AlalayGlyph"
Cohesion: 0.08
Nodes (24): AlalayGlyph, build, extra, FeatureRow, hint, icon, label, onPressed (+16 more)

### Community 66 - "settings_screen.dart"
Cohesion: 0.08
Nodes (24): ProfileController, build, createState, initState, PamilyaScreen, _PamilyaScreenState, build, ProfileScreen (+16 more)

### Community 67 - "Gemini HTTP Client"
Cohesion: 0.11
Nodes (17): _apiKey, baseUrl, _errorReason, fromUser, GeminiClient, GeminiTurn, generate, _http (+9 more)

### Community 68 - "../../../utils/strings_fil.dart"
Cohesion: 0.25
Nodes (8): PakingganController, build, _controller, createState, dispose, initState, PakingganScreen, _PakingganScreenState

### Community 69 - "Lai Message Model"
Cohesion: 0.11
Nodes (17): at, copyWith, failed, fallback, fromMap, id, isUser, kind (+9 more)

### Community 70 - "Practice Repository"
Cohesion: 0.11
Nodes (15): addLog, allLogs, _builder, dailyLimit, _database, _db, dueItems, forSource (+7 more)

### Community 71 - "brand_icons_test.dart"
Cohesion: 0.11
Nodes (15): bytes, canvas, _densities, image, load, loader, _loadLogoFont, main (+7 more)

### Community 72 - "main_shell.dart"
Cohesion: 0.07
Nodes (33): BasahinController, LaiController, LibraryController, ShellController, SpokenReplyMixin, build, build, build (+25 more)

### Community 73 - "Spoken Reply Mixin"
Cohesion: 0.11
Nodes (13): _caption, dispose, _disposed, feedback, isSpeaking, repeatCaption, repeatSlower, _replay (+5 more)

### Community 74 - "caption_view.dart"
Cohesion: 0.14
Nodes (13): build, CaptionView, compact, icon, label, onDark, onPressed, onRepeat (+5 more)

### Community 75 - "AI Interaction Model"
Cohesion: 0.11
Nodes (17): AiInteraction, AiPath, AiTask, copyWith, createdAt, fromMap, id, intent (+9 more)

### Community 76 - "Shell Controller and Logger"
Cohesion: 0.22
Nodes (6): AppTab, index, select, selectIndex, _tab, tabFor

### Community 77 - "paalala_controller_test.dart"
Cohesion: 0.17
Nodes (7): deleteQuietly, dispose, _engine, measureFrame, readFile, _recognizer, toDocument

### Community 78 - "PLAN Workflow and Tiers"
Cohesion: 0.17
Nodes (15): Feature checklist (9 steps), Feature planning rules (PLAN/ tiers), Git workflow (CI, AI review, protected paths), Document tiers S/M/L + data, Plan: feature-by-feature planning system, Agent rules for planning, alalay-acceptance-check skill, alalay-mvc / alalay-safety-and-voice skills (+7 more)

### Community 79 - "App Config"
Cohesion: 0.12
Nodes (15): aiConnectTimeout, aiTemperature, aiTimeout, AppConfig, chatContextTurns, chatHistoryLimit, consentVersion, dailyAiRequestCap (+7 more)

### Community 80 - "Gemini Prompts"
Cohesion: 0.12
Nodes (15): documentSchema, documentSystemInstruction, documentUserTurn, _enum, everydayReplyInstruction, history, IntentRequest, intentSchema (+7 more)

### Community 81 - "Text Matcher"
Cohesion: 0.11
Nodes (18): _accents, allowedDistance, answerMatches, containsKeyword, keywordRecall, levenshtein, lineCoverage, _min3 (+10 more)

### Community 82 - "gemini_service.dart"
Cohesion: 0.09
Nodes (18): AiFailure, AiService, answerDocumentQuestion, extractIntent, failed, lastFailure, phraseEverydayReply, reachable (+10 more)

### Community 83 - "app_database.dart"
Cohesion: 0.11
Nodes (11): close, createKey, DatabaseKeyStore, db, deleteKey, fileName, _keyName, openEncrypted (+3 more)

### Community 84 - "Family Message Model"
Cohesion: 0.12
Nodes (15): body, dbValue, FamilyMessage, FamilyMessageType, fromDb, fromMap, id, isExpired (+7 more)

### Community 85 - "Medicine Repository"
Cohesion: 0.12
Nodes (13): accept, activeOn, add, _clock, _database, _db, _deactivate, getById (+5 more)

### Community 86 - "Lock Gate Widget"
Cohesion: 0.12
Nodes (15): build, _checking, child, children, createState, _erase, flat, _Key (+7 more)

### Community 87 - "PLAN README (feature index and workflow)"
Cohesion: 0.17
Nodes (13): AppRoutes named routes + navigatorKey, PIN storage (alalai_lock_pin_v1, ^\d{4}$), Sprint 2 stubs (/researcher, family pairing), Open phone check (PIN flow, labels, 4th size confirm), 2026-12-06 Setup: PIN step, text sizes, Magpatuloy (tier S), Architecture template (tier L), Feature index (status table), Feature: Paalala (reminders) (+5 more)

### Community 88 - "list_row.dart"
Cohesion: 0.14
Nodes (13): build, divider, icon, label, ListRow, onTap, PillTone, semanticLabel (+5 more)

### Community 89 - "UI redesign v2"
Cohesion: 0.09
Nodes (18): AiJsonValidator, cleanJson, document, intent, reply, _article, _blankToNull, _clean (+10 more)

### Community 90 - "../../../models/app_settings.dart"
Cohesion: 0.08
Nodes (19): aiCallsToday, allLogsForExport, _clock, _database, _db, record, clear, _database (+11 more)

### Community 91 - "task_bodies.dart"
Cohesion: 0.05
Nodes (44): SetupTaskController, SetupTask, build, _c, createState, _finish, headingFor, initState (+36 more)

### Community 92 - "State"
Cohesion: 0.07
Nodes (25): BasahinScreen, _BasahinScreenState, _Frame, _FrameState, HighlightedText, _HighlightedTextState, LockGate, _LockGateState (+17 more)

### Community 94 - "Practice Log Model"
Cohesion: 0.15
Nodes (12): askedAt, box, dbValue, fromDb, fromMap, id, practiceItemId, PracticeLog (+4 more)

### Community 95 - "Detected Date Model"
Cohesion: 0.14
Nodes (11): date, DateLabel, DetectedDate, hashCode, hasTime, label, offersReminder, operator (+3 more)

### Community 96 - "Scanned Document Model"
Cohesion: 0.14
Nodes (12): capturedAt, fullText, height, isEmpty, left, lines, _ordered, rowTolerance (+4 more)

### Community 97 - "setup_controller_test.dart"
Cohesion: 0.15
Nodes (12): clock, database, feedback, goTo, grantRequired, main, permissions, settings (+4 more)

### Community 98 - "list_card.dart"
Cohesion: 0.17
Nodes (11): build, headline, icon, label, ListCard, onPressed, onTap, SmallPill (+3 more)

### Community 99 - "AI Fallback Controllers"
Cohesion: 0.16
Nodes (13): AiService (abstract), BasahinController, LaiController, NullAiService, Online with offline fallback flow, SafetyRules (checked before AI), LaiController (offline fallback edit), LocalLlmService (abstract) (+5 more)

### Community 100 - "Launcher Icon Config"
Cohesion: 0.14
Nodes (14): flutter_launcher_icons, adaptive_icon_background, adaptive_icon_foreground, adaptive_icon_foreground_inset, android, image_path, ios, macos (+6 more)

### Community 101 - "Edge AI Engine"
Cohesion: 0.12
Nodes (10): _cancel, cancelInstall, EdgeAiEngine, generate, init, install, isInstalled, uninstall (+2 more)

### Community 102 - "settings_screen.dart"
Cohesion: 0.08
Nodes (31): SetupController, SetupStep, build, didChangeAppLifecycleState, initState, build, busy, _ConsentStep (+23 more)

### Community 103 - "Reminder Response Model"
Cohesion: 0.15
Nodes (11): answer, answeredAt, dbValue, fromDb, fromMap, fromSpoken, id, ReminderAnswer (+3 more)

### Community 104 - "Safety Rules"
Cohesion: 0.17
Nodes (9): _accents, check, isMedical, isUrgent, _medical, normalize, _re, SafetyVerdict (+1 more)

### Community 105 - "highlighted_text.dart"
Cohesion: 0.18
Nodes (9): build, createState, didUpdateWidget, _keys, _line, lines, readingLine, wordEnd (+1 more)

### Community 106 - "Alalay Project Overview"
Cohesion: 0.18
Nodes (11): Alalay, mvc_imports_test architecture test, Basahin (read printed text aloud), SQLCipher encrypted database with Keystore key, GEMINI_API_KEY, Offline Gemma local model (LOCAL_MODEL_URL/SHA256/BYTES), Paalala (reminders), Sanayin (recall practice) (+3 more)

### Community 107 - "reminder_rows.dart"
Cohesion: 0.17
Nodes (9): ReminderEntry, at, build, divider, entry, reminderIcon, reminderPill, ReminderRow (+1 more)

### Community 108 - "Validation and DbCodec"
Cohesion: 0.17
Nodes (10): DbCodec, dosePattern, emptyToNull, field, fromBool, fromDate, message, toBool (+2 more)

### Community 109 - "practice_question_builder.dart"
Cohesion: 0.14
Nodes (11): answerOf, build, itemLocationDays, keywords, _matcher, _monthsEn, noteDays, PracticeQuestion (+3 more)

### Community 110 - "Scam Detector"
Cohesion: 0.17
Nodes (10): check, indicators, isScam, _pinOrOtp, _prizeClaim, safe, ScamCheckResult, ScamDetector (+2 more)

### Community 112 - "Text size presets 1.0/1.2/1.4 + 2.0 emergency (nearestPreset)"
Cohesion: 0.20
Nodes (11): AlalayColors theme extension (context.colors), AlalayTheme design tokens (theme.dart), ConfirmCard widget, AppSettings.emergencyTextSize (2.0), Shared widgets catalogue, StringsFil (all UI strings), Global textScaler (SettingsController.textScale, 1.0-2.2x), inputDecorationTheme labelStyle / floatingLabelStyle fix (+3 more)

### Community 113 - "paalala_controller_test.dart"
Cohesion: 0.12
Nodes (16): ReminderRepository, c, clock, database, _FailingAnswers, feedback, firstMedicine, main (+8 more)

### Community 114 - "validation_exception.dart"
Cohesion: 0.18
Nodes (9): AiDocumentAnswer, answer, copyWith, dates, found, fromMap, quotedLine, toMap (+1 more)

### Community 115 - "Permission Service"
Cohesion: 0.17
Nodes (6): _handler, _map, openSettings, request, status, _system

### Community 116 - "theme_contrast_test.dart"
Cohesion: 0.18
Nodes (9): Lai and AI layer architecture, AiInteractionRepository, GeminiAiService, Name masking as PANGALAN before AI calls, Gemini REST generateContent API contract, HttpGeminiClient, LocalQuestions, NameMask (+1 more)

### Community 117 - "package:flutter/material.dart"
Cohesion: 0.18
Nodes (10): FakeNotifications, NotificationService / FlutterNotificationService, PaalalaController, PaalalaScreen, Reminder model state machine, ReminderRepository.recordAnswer transaction, Notification-tap routing via navigatorKey (warm and cold), alarmId = notification_id*10 + attempt (+2 more)

### Community 118 - "package:alalay/config/theme.dart"
Cohesion: 0.20
Nodes (10): PakingganController, Pakinggan implementation plan, PakingganScreen, CH-13 continuous captioning requirement, I-save ito conversation note save, Pakinggan (Caption Mode), Scam Shield acceptance criteria, Scam Shield AI handoff (+2 more)

### Community 119 - "home_screen.dart"
Cohesion: 0.09
Nodes (13): HomeController, _routeReminderTaps, build, FeaturesScreen, _openBasahin, _openSanayin, _openTask, _taskText (+5 more)

### Community 120 - "Lai chatbot acceptance criteria"
Cohesion: 0.12
Nodes (11): _auth, authenticate, canUseFingerprint, checkPin, clearPin, hasPin, _local, _pinKey (+3 more)

### Community 121 - "name_mask.dart"
Cohesion: 0.20
Nodes (7): mask, NameMask, _names, _titles, _token, unmask, unmaskOrNull

### Community 122 - "package:alalay/config/theme.dart"
Cohesion: 0.14
Nodes (8): hi, la, lb, lo, main, _ratio, main, pump

### Community 123 - "Brand and Dark Mode Plan"
Cohesion: 0.20
Nodes (9): Launcher icon change (flutter_launcher_icons), R4 contrast >= 7:1 (NF-05), Brand+dark acceptance criteria R1-R7, AlalayColors ThemeExtension, AlalayLogo / AlalayLogoPainter, LightSurface widget, Brand logo + Light/Dark design copy PRD, UI audit findings (12 items, P0-P3) (+1 more)

### Community 124 - "Lai and Offline AI Decisions"
Cohesion: 0.20
Nodes (6): Lai phone check with a real key, Lai AI handoff (built, phone check pending), AiJsonValidator, Offline Lai AI handoff, Offline Lai implementation plan (phases 0-4), Phase 0 spike: plugin, minSdk, build, phone check

### Community 125 - "Date Reminders Plan"
Cohesion: 0.20
Nodes (8): Paalala acceptance criteria (PA-01 to PA-09), Real-phone verification (reboot, swiped away, full-screen revoked), settings date_reminder_evening/morning columns (schema v3), BasahinController.acceptDateOffer creates reminder pair, Evening-before and morning-of date reminders (PA-07), Paalala confirm-only reminders feature, Repeat every 10 min up to 3 then missed (PA-05), 7-day rolling medicine reminder window (FR-2)

### Community 127 - "lock_service_test.dart"
Cohesion: 0.15
Nodes (13): Assumptions, Dependencies and constraints, Functional requirements, Goals, Non-functional requirements, Open questions, Overview, Problem (+5 more)

### Community 128 - "Lai implementation plan (6 phases)"
Cohesion: 0.22
Nodes (6): Alalay (voice-first memory assistant), app.dart DI root (MultiProvider), Injected Clock / FixedClock, mvc_imports_test.dart (architecture test), Test fakes (test/helpers/fakes.dart), Testing rules (360x740, test DB, fakes)

### Community 129 - "Lai Chat Feature Plan"
Cohesion: 0.22
Nodes (7): chat_messages table (schema v7), ChatRepository, Dose blanking via LaiMessage.safe, LaiMessage model, Lai chatbot feature (voice save/recall/remind/answer), Online/offline chat addendum (2026-12-02), CH-11 urgent words show call and 911 buttons

### Community 130 - "SettingsController (model state)"
Cohesion: 0.25
Nodes (8): dev_dependencies, flutter_launcher_icons, flutter_lints, flutter_test, integration_test, sqflite_common_ffi, sdk, sdk

### Community 131 - "package:flutter/foundation.dart"
Cohesion: 0.25
Nodes (5): AppLogger, error, info, _log, warn

### Community 132 - "package:flutter/material.dart"
Cohesion: 0.09
Nodes (15): build, ComingSoonScreen, title, build, greeting, HomeHeader, _SpeakerDisc, build (+7 more)

### Community 133 - "Setup split: implementation plan"
Cohesion: 0.20
Nodes (7): Phase 1: Model + schema v8, Phase 2: Short Setup, Phase 3: SetupTaskController, Phase 4: Task screen, Home card, wiring, Phase 5: Verification, Phase overview, Setup split: implementation plan

### Community 134 - "setup_screen.dart"
Cohesion: 0.08
Nodes (21): _BottomBar, createState, current, dispose, _finish, forwardEnabled, forwardLabel, forwardLabelFor (+13 more)

### Community 135 - "Data model template"
Cohesion: 0.33
Nodes (6): Model contract (validate/copyWith/toMap/fromMap, DbCodec), Name masking ([PANGALAN]) in GeminiAiService, SQLCipher database (schema v7, 11 tables), Schema migration step (onUpgrade, schema_migration_test), Data model safety checks (no dose, DbCodec, eraseAllData order), Data model template

### Community 136 - "AI handoff template"
Cohesion: 0.46
Nodes (8): check_replies.py (safety-and-voice script), Definition of Done, Acceptance criteria template, AI handoff template, Validation commands (format, analyze, test, check_replies), Implementation plan template, ASSUMPTION lines and FR-n feature requirements, PRD template

### Community 137 - "static const String"
Cohesion: 0.18
Nodes (6): emergencyNumber, openDialer, LocalQuestion, LocalQuestions, match, _tail

### Community 138 - "Offline Lai Plan"
Cohesion: 0.29
Nodes (6): Offline Lai acceptance criteria (FR-1 to FR-5), FR-3 checksum mismatch deletes model, FR-5 local model timeout fallback, Gemma 3 1B IT litertlm model, Group-hosted model with SHA-256 check, Offline Lai (on-device AI) feature

### Community 139 - "pubspec.yaml"
Cohesion: 0.29
Nodes (6): description, environment, sdk, name, publish_to, version

### Community 140 - "Fonts and Assets"
Cohesion: 0.29
Nodes (7): flutter, fonts, uses-material-design, asset, family, fonts, weight

### Community 141 - "camera_guidance.dart"
Cohesion: 0.17
Nodes (10): brightness, CameraHint, darkThreshold, evaluate, FrameStats, GuidanceRules, lineCount, median (+2 more)

### Community 142 - "Analysis Options"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 143 - "ReplyTemplates (all spoken TTS strings)"
Cohesion: 0.29
Nodes (7): ReplyTemplates (all spoken TTS strings), SpokenReplyMixin (say, safeNotify, caption), ReplyTemplates.largestTextConfirm, SetupController.setSharedPhone(false) -> LockService.clearPin, ReplyTemplates.setupLock (setupPinPrompt removed), May kahati po PIN step (Magpatuloy saves PIN), Main flow sequence (Senior -> View -> Controller -> Repository)

### Community 144 - "gemini_service_test.dart"
Cohesion: 0.16
Nodes (8): ai, main, noKey, ai, callsToday, client, main, now

### Community 145 - "Lai Online/Offline Fixes"
Cohesion: 0.33
Nodes (5): AiService.lastFailure / AiFailure, Fix: Lai showed Offline with internet, Fix: Lai said Pakiulit po with internet, R8 -dontwarn rules for ML Kit recognizers, SpeechToTextService ends turn on done with 2.5s fallback

### Community 146 - "Lai Acceptance Criteria"
Cohesion: 0.40
Nodes (6): Gemini safety intents (medical_advice, urgent) were dropped, Lai chatbot acceptance criteria, CC-03 repeat-back before write, CC-05 medical advice refusal, CH-11 urgent phrases show 911 and family buttons, CH-12 core features work in airplane mode

### Community 147 - "Paalala Handoff and Sync"
Cohesion: 0.33
Nodes (6): Known issue: PinnedConfirm answer buttons commented out, Paalala AI handoff (built, check pending), Time-zone change limit: stored instant retained, answer(ReminderAnswer) flow, Paalala implementation plan (7 phases), PaalalaController.sync() reconcile and reschedule

### Community 148 - "Setup split: AI handoff"
Cohesion: 0.20
Nodes (10): Blockers and open questions, Context, Decisions, Files touched, Known issues, Next recommended action, Progress, Read before coding (+2 more)

### Community 149 - "String?"
Cohesion: 0.10
Nodes (16): build, label, MicBar, onPressed, build, child, onTap, OptionTile (+8 more)

### Community 150 - "Playwright MCP Config"
Cohesion: 0.50
Nodes (3): npx, playwright, @playwright/mcp

### Community 151 - "Edge AI Engine Plan"
Cohesion: 0.50
Nodes (3): EdgeAiLocalLlmService, flutter_edge_ai LiteRT-LM engine, LocalEngine interface wrapping plugin

### Community 152 - "Pakinggan Handoff"
Cohesion: 0.50
Nodes (4): Pakinggan caption mode acceptance (CH-13), PakingganController, PakingganScreen, Pakinggan AI handoff (built, check pending)

### Community 155 - "gemini_service.dart"
Cohesion: 0.12
Nodes (13): AiLogCallback, _alternating, answerDocumentQuestion, _classify, _client, _countCallsToday, DailyAiCountQuery, extractIntent (+5 more)

### Community 156 - "Basahin Quote Matching"
Cohesion: 0.67
Nodes (3): Gemini adapter owns masking, online switch, quote check, DocumentRules.quotesDocument (70% word match), Follow-up: wrong number in quote still passes

### Community 157 - "Basahin Scam Integration"
Cohesion: 0.67
Nodes (3): BasahinController, BasahinScreen, ScamDetector

### Community 158 - "gemini_client_test.dart"
Cohesion: 0.18
Nodes (8): GeminiHttpException, client, main, reply, seen, seenBody, server, status

### Community 175 - "Setup split: acceptance criteria"
Cohesion: 0.22
Nodes (8): Definition of Done, Edge cases, Error handling, PRD requirements, Setup split: acceptance criteria, Tests required, UI / accessibility (every feature), User flows

### Community 177 - "2026-12-07 · Three text sizes (tier S)"
Cohesion: 0.33
Nodes (5): 2026-12-07 · Three text sizes (tier S), Follow-up the same day: header spacing at larger sizes (user's phone screenshots), Open, Verified, What changed and why (user request)

### Community 178 - "dart:io"
Cohesion: 0.18
Nodes (7): dartFiles, expectNone, importsFrom, main, sqfliteImport, widgetImports, main

### Community 179 - "Gemini REST (HttpGeminiClient + GeminiAiService)"
Cohesion: 0.40
Nodes (6): AppConfig (Gemini model, timeouts, caps, promptVersion), Known issue: Gemini key in the APK, Gemini REST (HttpGeminiClient + GeminiAiService), LocalLlmService (on-device Gemma), Feature: Alalay Chatbot (lai), Feature: Offline Lai (on-device AI)

### Community 180 - "synonyms.dart"
Cohesion: 0.22
Nodes (5): canonicalize, groups, _matcher, _toCanonical, variantsOf

### Community 181 - "bool get"
Cohesion: 0.25
Nodes (6): available, cancelDownload, download, installed, remove, reply

### Community 182 - "List"
Cohesion: 0.25
Nodes (5): enabled, FeedbackPattern, _hasVibrator, timings, vibrate

### Community 183 - "../../../models/app_settings.dart"
Cohesion: 0.29
Nodes (5): _database, _db, eraseAllData, load, save

### Community 184 - "Clock"
Cohesion: 0.47
Nodes (5): advance, Clock, FixedClock, _now, SystemClock

### Community 185 - "LocalLlmService"
Cohesion: 0.50
Nodes (4): EdgeAiLocalLlmService, LocalLlmService, NullLocalLlmService, FakeLocalLlm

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
- **3120 isolated node(s):** `AlalayTheme`, `_font`, `minButtonHeight`, `gutter`, `brandInk` (+3115 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 3433 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **24 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `AppDatabase` connect `App DI Root (app.dart, main.dart)` to `render_test.dart`, `Architecture template (tier L)`, `setup_task_controller_test.dart`, `gemini_service.dart`, `lai_controller_test.dart`, `render_test.dart`, `basahin_controller_test.dart`, `package:alalay/services/database/app_database.dart`, `paalala_controller_test.dart`, `home_controller_test.dart`, `Reminder Repository`, `../../../models/app_settings.dart`, `GeminiAiService / HttpGeminiClient (REST)`, `Practice Repository`, `app_database.dart`, `Medicine Repository`, `../../../models/app_settings.dart`, `setup_controller_test.dart`, `paalala_controller_test.dart`?**
  _High betweenness centrality (0.044) - this node is a cross-community bridge._
- **What connects `AlalayTheme`, `_font`, `minButtonHeight` to the rest of the system?**
  _3120 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `UI Strings (StringsFil)` be split into smaller, more focused modules?**
  _Cohesion score 0.0047169811320754715 - nodes in this community are weakly interconnected._
- **Why does `SettingsController` connect `gemini_service.dart` to `Setup Controller`, `Basahin Controller`, `Lai and Paalala Controllers`, `setup_task_controller.dart`, `Profile Controller`, `Library Controller`, `Paalala Controller`, `App DI Root (app.dart, main.dart)`, `Sanayin and Settings Controller Logic`, `setup_task_controller_test.dart`, `Settings Controller`, `lai_controller_test.dart`, `basahin_controller_test.dart`, `paalala_controller_test.dart`, `main_shell.dart`, `gemini_service.dart`, `State`, `setup_controller_test.dart`, `home_screen.dart`?**
  _High betweenness centrality (0.034) - this node is a cross-community bridge._
- **Should `Theme Tokens (AlalayTheme)` be split into smaller, more focused modules?**
  _Cohesion score 0.013333333333333334 - nodes in this community are weakly interconnected._

### Low-confidence Hints
_AMBIGUOUS edges — the extractor was unsure. Verify before acting on these._

- **What is the exact relationship between `Alalay Brand Mark (gold 'i' person glyph)` and `Monochrome Themed Launcher Icon (hdpi)`?**
  _Edge tagged AMBIGUOUS (relation: implements) - confidence is low._
- **What is the exact relationship between `Alalay Brand Mark (gold 'i' person glyph)` and `ic_stat_alalai notification icon (hdpi)`?**
  _Edge tagged AMBIGUOUS (relation: implements) - confidence is low._