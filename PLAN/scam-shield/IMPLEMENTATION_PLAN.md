# Scam & Fraud Shield (BA-11): implementation plan

| | |
|---|---|
| **Status** | Draft |
| **Last updated** | 2026-12-02 |

Phases follow strict MVC layer order: **Service/NLP → Controller → View → Wiring**.

---

## Phase 1 — Scam detection rules (`services/nlp/`)
**Status:** Pending  
**Objective:** Implement pure-Dart offline scam detection rules for PIN/OTP requests, unknown links, and prize claims.  
**Files:**
- Create `lib/services/nlp/scam_detector.dart`
- Create `test/services/nlp/scam_detector_test.dart`
**Tasks:**
- [ ] 1.1 Define `ScamCheckResult` and `ScamIndicator` enum (`pinOrOtp`, `unknownLink`, `prizeClaim`).
- [ ] 1.2 Implement `ScamDetector` with offline regex/keyword rules for PIN/OTP, unknown links, and prize claims.
- [ ] 1.3 Write unit tests covering positive matches and negative (safe bill/medicine) cases.
**Dependencies:** None.  
**Validation:** `flutter test test/services/nlp/scam_detector_test.dart`

## Phase 2 — Controller integration (`BasahinController`)
**Status:** Pending  
**Objective:** Flag suspicious `ScannedDocument`s before `readAloud()` in `BasahinController`.  
**Files:**
- Modify `lib/controllers/basahin_controller.dart`
- Modify `lib/utils/reply_templates.dart`
- Modify `test/controllers/basahin_controller_test.dart`
**Tasks:**
- [ ] 2.1 Add `ReplyTemplates.scamWarning` (with "po", ≤ 3 sentences).
- [ ] 2.2 Run `ScamDetector` in `BasahinController.showDocument()` before `readAloud()`; expose `scamResult` / `isScamFlagged` and `proceedReadingFlagged()` / `dismissScamWarning()`.
- [ ] 2.3 Add controller tests for flagged vs. safe documents.
**Dependencies:** Phase 1.  
**Validation:** `flutter test test/controllers/basahin_controller_test.dart` and `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py`

## Phase 3 — View & Strings (`BasahinScreen`)
**Status:** Pending  
**Objective:** Display the scam warning banner/card in `BasahinScreen` with accessible buttons.  
**Files:**
- Modify `lib/utils/strings_fil.dart`
- Modify `lib/views/screens/basahin/basahin_screen.dart`
- Modify `test/views/basahin_screen_test.dart` (or create if needed)
**Tasks:**
- [ ] 3.1 Add Filipino UI strings to `StringsFil`.
- [ ] 3.2 Render the scam warning card in `BasahinScreen` when `controller.isScamFlagged` is true, with `Semantics` and ≥ 64 dp buttons.
- [ ] 3.3 Add widget tests verifying warning display and 2.2× text scale.
**Dependencies:** Phase 2.  
**Validation:** `dart format lib/ test/`, `flutter analyze`, `flutter test`
