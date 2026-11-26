# Sanayin: implementation plan

| | |
|---|---|
| **Status** | Built, check pending |
| **Requires** | PRD.md and ACCEPTANCE_CRITERIA.md at **Approved** before Phase 1 starts |
| **Last updated** | 2026-11-26 |

## Phase overview

| # | Phase | Status | Depends on | PRD IDs |
|---|---|---|---|---|
| 1 | Log box + schema v4 | Completed | none | SA-09 |
| 2 | Question builder | Completed | none | SA-03, SA-04 |
| 3 | Repository sync | Completed | 1, 2 | SA-02, SA-04, SA-09 |
| 4 | Practice alarm | Completed | none | SA-01 |
| 5 | Controller | Completed | 1, 3, 4 | SA-01, SA-02, SA-05–SA-08 |
| 6 | Strings and screen | Completed | 5 | SA-07, CC-01, CC-02, NF-06, NF-07 |
| 7 | Wiring | Completed | 4, 5, 6 | SA-01 |
| 8 | Acceptance and phone check | Not Started | 1–7 | all |

---

## Phase 1: Log box + schema v4

**Objective:** every practice log stores the box it was asked from.

**Files:**
- `lib/models/practice_log.dart` (edit)
- `lib/services/database/schema.dart` (edit: version 4, create table, upgrade step)
- `lib/repositories/practice_repository.dart` (edit: `addLog` keeps `box`)
- `test/models/practice_log_test.dart` (new), `test/services/database/schema_migration_test.dart` (edit), `test/repositories/repositories_test.dart` (edit)

**Tasks:**
- [x] 1.1 `PracticeLog.box` + `validate()` (1–5) + `toMap/fromMap`
- [x] 1.2 Schema v4 `onCreate` + `onUpgrade` step (see [DATA_MODEL.md](DATA_MODEL.md))
- [x] 1.3 `addLog` returns and stores `box`

**Architecture notes:** SQL only in `repositories/` and `services/database/`.

**Tests / validation:**
- [ ] migration test: v3 rows survive, `box` defaults to 1
- [ ] `flutter analyze` clean · `flutter test` green

**Outcome:** SA-09 data shape exists.

---

## Phase 2: Question builder

**Objective:** a pure class turns a `Memory` into a question and keywords, or null.

**Files:**
- `lib/services/nlp/practice_question_builder.dart` (new)
- `test/services/nlp/practice_question_builder_test.dart` (new)

**Tasks:**
- [x] 2.1 Fixed Filipino templates per category (SA-03); every question uses "po"
- [x] 2.2 `eligible(memory, now)` per SA-04: personal info always; dated items until `eventDate` passes; conversation notes ≤ 7 days; item location only if latest for that item and ≤ 3 days; home check and medicine log never
- [x] 2.3 Keywords from the saved fields, normalized with `TextMatcher`

**Architecture notes:** no Flutter, no repository imports; no dose text can be produced.

**Tests / validation:**
- [ ] one test per SA-04 row, plus a no-dose test
- [ ] `flutter analyze` clean · `flutter test` green

**Outcome:** SA-03 and the eligibility half of SA-04 are proven.

---

## Phase 3: Repository sync

**Objective:** practice items exist for eligible memories and retire when they expire.

**Files:**
- `lib/repositories/practice_repository.dart` (edit; may import `MemoryRepository` data via models only, so pass memories in rather than importing the repository)
- `test/repositories/repositories_test.dart` (edit)

**Tasks:**
- [x] 3.1 `syncFromMemories(List<Memory>, now)`: insert missing items once (`forSource` check), retire ineligible or expired ones (`retireForSource`)
- [x] 3.2 `recordAnswer(item, result, now)`: update item and `addLog` in one transaction (NF-11)

**Tests / validation:**
- [ ] second sync inserts nothing; expired date retires; newer item location retires the old one
- [ ] `flutter analyze` clean · `flutter test` green

**Outcome:** `dueItems` returns correct, ≤ 3, lowest-box-first items (SA-02).

---

## Phase 4: Practice alarm

**Objective:** a daily alert at the practice time that opens `/sanayin`.

**Files:**
- `lib/services/notification_service.dart` (edit: `schedulePractice`, `cancelPractice`, tap payload, launch detail)
- `test/helpers/fakes.dart` (edit: `FakeNotifications`)

**Tasks:**
- [x] 4.1 Fixed practice notification id outside the reminder id range; daily repeat at `practiceHour:practiceMinute`
- [x] 4.2 Generalize payload parsing so `reminder:<id>` still works and `practice` is recognized
- [x] 4.3 Fake records scheduled practice calls

**Architecture notes:** load the `flutter-android-reminders` skill; services never import controllers.

**Tests / validation:**
- [ ] existing Paalala tests still pass
- [ ] `flutter analyze` clean · `flutter test` green

**Outcome:** SA-01 alarm exists; real firing is a phone check.

---

## Phase 5: Controller

**Objective:** the session state machine.

**Files:**
- `lib/controllers/sanayin_controller.dart` (new)
- `test/controllers/sanayin_controller_test.dart` (new)

**Tasks:**
- [x] 5.1 `start()`: sync, load due items, say invitation (SA-01)
- [x] 5.2 `answer(text)` / `dontRemember()`: check with `TextMatcher.answerMatches`, `afterCorrect` / `afterWrong`, log via `recordAnswer` (SA-05, SA-06, SA-09)
- [x] 5.3 `later()`: `postpone` item or re-invite, box unchanged (SA-01)
- [x] 5.4 Feedback and retest of missed items once (SA-07, SA-08)
- [x] 5.5 Catch repository/service errors, speak a template, never throw to the UI

**Architecture notes:** `SpokenReplyMixin.say()`, `safeNotify()`, injected `Clock`; no `tts.speak()` directly.

**Tests / validation:**
- [ ] max 3, lowest box first, correct → box+1, Box 5 stays, wrong/forgot → Box 1, postpone keeps box, retest once, one log per answer
- [ ] `flutter analyze` clean · `flutter test` green

**Outcome:** SA-01, SA-02, SA-05–SA-09 proven with fakes.

---

## Phase 6: Strings and screen

**Objective:** the senior-facing screen.

**Files:**
- `lib/utils/reply_templates.dart`, `lib/utils/strings_fil.dart` (edit)
- `lib/views/screens/sanayin/sanayin_screen.dart` (new)
- `test/views/sanayin_screen_test.dart` (new)

**Tasks:**
- [x] 6.1 Replies: invitation, closing, nothing-due, "Tama po! Magaling.", "Ayos lang po. Ang itinala ninyo: …"; check with `alalay-safety-and-voice`
- [x] 6.2 Screen with `CaptionView`, `BigActionButton`, mic + typed answer, "Hindi ko po maalala", "Mamaya na lang"; `Semantics` on all controls
- [x] 6.3 Do not use `PinnedConfirm` (known broken)

**Tests / validation:**
- [ ] screen at 360×740 and 2.2× text, no overflow; no score text
- [ ] `flutter analyze` clean · `flutter test` green

**Outcome:** SA-07 wording and accessibility rows proven.

---

## Phase 7: Wiring

**Objective:** feature reachable and alarm kept in sync.

**Files:**
- `lib/app.dart`, `lib/routes/app_routes.dart`, `lib/views/screens/shell/main_shell.dart` (edit)
- `lib/views/screens/features/features_screen.dart` (check the Sanayin button)

**Tasks:**
- [x] 7.1 Provide `SanayinController`; route `/sanayin` to `SanayinScreen`
- [x] 7.2 Notification tap opens `/sanayin` (cold and warm start)
- [x] 7.3 Resume/start re-schedules the practice alarm; changing the practice time in Settings reschedules it

**Tests / validation:**
- [ ] `flutter test test/architecture/` · `flutter build apk --debug`

**Outcome:** Sanayin usable end to end.

---

## Phase 8: Acceptance and phone check

**Objective:** prove SA-01–SA-09 and hand to the user.

**Tasks:**
- [ ] 8.1 Run `alalay-acceptance-check`; fill the Evidence column in ACCEPTANCE_CRITERIA.md
- [ ] 8.2 **Stop.** User checks on a phone: alarm with app closed, reboot, airplane-mode session, 2.2× text
- [ ] 8.3 After "continue": set README index row to **Done**

**Outcome:** feature Done.
