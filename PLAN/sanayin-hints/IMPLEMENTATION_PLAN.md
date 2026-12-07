# Scaffolded Hints on Misses: implementation plan

| | |
|---|---|
| **Status** | Completed |
| **Last updated** | 2026-12-07 |

Phases follow strict MVC layer order: **Controller → View**.

---

## Phase 1 — Controller hint state & retry flow (`SanayinController`)
**Status:** Completed  
**Objective:** Offer a category or first-letter hint on the first miss before revealing `_savedAnswer`.  
**Files:**
- Modify `lib/controllers/sanayin_controller.dart`
- Modify `lib/utils/reply_templates.dart`
- Modify `test/controllers/sanayin_controller_test.dart`
**Tasks:**
- [x] 1.1 Add `ReplyTemplates.practiceHintCategory(...)` (with "po", ≤ 3 sentences).
- [x] 1.2 Add `hintText` / `hasHint` state, `revealAnswer()`, and category hint logic (up to 2 times) in `SanayinController`.
- [x] 1.3 Add controller tests for hint, retry, and reveal flows.
**Validation:** `flutter test --no-pub test/controllers/sanayin_controller_test.dart`

## Phase 2 — View & Strings (`SanayinScreen`)
**Status:** Completed  
**Objective:** Display the hint card and "Ipakita ang sagot" button in `SanayinScreen`.  
**Files:**
- Modify `lib/utils/strings_fil.dart`
- Modify `lib/views/screens/sanayin/sanayin_screen.dart`
- Modify `test/views/sanayin_screen_test.dart`
**Tasks:**
- [x] 2.1 Add Filipino UI strings to `StringsFil`.
- [x] 2.2 Render the hint banner and "Ipakita ang sagot" button in `SanayinScreen` when `c.hasHint` is true.
- [x] 2.3 Verified via `sanayin_screen_test.dart` and `mvc_imports_test.dart` (9/9 passed).
**Validation:** `dart format lib/ test/`, `flutter analyze --no-pub`, `flutter test --no-pub`
