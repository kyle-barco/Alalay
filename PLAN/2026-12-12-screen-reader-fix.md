# 2026-12-12 · Screen reader (header speaker icon) fix (tier S)

| Field | Value |
|---|---|
| Status | Built, check pending (phone check open) |
| Last updated | 2026-12-12 |
| PRD IDs | HO-01, HO-02, MA-01, SE-01, NF-06, NF-07, NF-13, NF-14 |

## Confirmed root causes

1. **Decorative header speaker icon (`onTap: null`)**: The top-right speaker disc (`AlalayGlyph.volume`) on all four screens that show it — **Home** (`HomeHeader`), **Mga Gamit** (`FeaturesScreen`), **Mga Alaala** (`LibraryScreen`), and **Profile** (`ProfileScreen`) — was instantiated as a decorative `HeaderDisc(icon: AlalayGlyph.volume)` with no `onTap` callback. `HeaderDisc` skips `InkResponse` and wraps in `ExcludeSemantics` whenever `onTap == null`, so taps had no effect.
2. **No screen-reading coordinator or ordered content extraction**: While `TtsService` (`FlutterTtsService`) was already initialized and configured via `SettingsController` with `awaitSpeakCompletion(true)`, there was no shared controller to read the active screen's displayed cards and lines sequentially from top to bottom, invert the speaker icon state while reading, or stop on a second tap / tab switch.

## Changes implemented

- [`lib/controllers/screen_reader_controller.dart`](../lib/controllers/screen_reader_controller.dart): added shared `ScreenReaderController` (`ChangeNotifier`) using existing `TtsService` and `FeedbackService`. Reads non-empty lines sequentially in exact order with cancellation/run-ID guarding, active line tracking (`currentLine`, `currentIndex`, `isSpeakingLine`), vibration feedback on start, immediate stop on second tap (`toggle`), error handling via `AppLogger.error`, and cleanup on `dispose`.
- [`lib/views/widgets/readable_text.dart`](../lib/views/widgets/readable_text.dart): added `ReadableText` widget that highlights the actively spoken line (yellow `AlalayTheme.highlight` + `onAccent` + underline on standard/dark surfaces; inverted `discOnAccent` + `accent` + underline on yellow `accent` cards) and auto-scrolls the active line into view.
- [`lib/app.dart`](../lib/app.dart): registered `ChangeNotifierProvider<ScreenReaderController>`.
- [`lib/utils/strings_fil.dart`](../lib/utils/strings_fil.dart): added Filipino semantics labels `readScreen` (`'Basahin ang screen'`) and `stopReadingScreen` (`'Itigil ang pagbasa'`).
- [`lib/views/widgets/page_header.dart`](../lib/views/widgets/page_header.dart): added shared `ScreenReaderButton` wrapping `HeaderDisc(icon: AlalayGlyph.volume, filled: reading, ...)` so the icon fills yellow (`AlalayTheme.accent` with dark `AlalayTheme.onAccent` icon) while actively reading and toggles stop when tapped again.
- [`lib/views/widgets/home_header.dart`](../lib/views/widgets/home_header.dart): replaced decorative `_SpeakerDisc` with `ScreenReaderButton` when `readLines` is provided.
- [`lib/views/screens/home/home_screen.dart`](../lib/views/screens/home/home_screen.dart), [`lib/views/screens/features/features_screen.dart`](../lib/views/screens/features/features_screen.dart), [`lib/views/screens/library/library_screen.dart`](../lib/views/screens/library/library_screen.dart), [`lib/views/screens/profile/profile_screen.dart`](../lib/views/screens/profile/profile_screen.dart): wired `ScreenReaderButton` with ordered top-to-bottom, card-by-card, line-by-line text builders reflecting live displayed content.
- [`lib/views/screens/shell/main_shell.dart`](../lib/views/screens/shell/main_shell.dart): stops active screen reading on tab switch and app pause.
- [`test/controllers/screen_reader_controller_test.dart`](../test/controllers/screen_reader_controller_test.dart) and [`test/views/screen_reader_test.dart`](../test/views/screen_reader_test.dart): added 11 unit and widget tests covering sequential ordering, yellow active state, toggle-to-stop, error handling, all 4 screens, tab-switch cancellation, and 2.2× text scale without overflow.

## Validation results

- `dart format lib/ test/`: formatted cleanly.
- `flutter analyze`: **No issues found!**
- `flutter test test/architecture/`: **6 passed, 0 failed.**
- `flutter test test/controllers/screen_reader_controller_test.dart test/views/screen_reader_test.dart`: **11 passed, 0 failed.**
- Full `flutter test`: **739 passed, 6 skipped, 4 failed** — all 4 failures are pre-existing in `test/views/settings_pages_test.dart` (unrelated to screen reading).
- `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py`: 4 pre-existing findings in `lib/utils/reply_templates.dart` (untouched by this fix).

## Required real-device verification (open)

- [ ] Build and run on a connected Android phone: `flutter run --release --dart-define-from-file=secrets.json`.
- [ ] On **Home**: tap the top-right speaker icon. Confirm the icon fills yellow, Alalay reads the header, action cards, setup task card (if shown), next reminder card, and practice card sequentially from top to bottom without skipping or overlapping, and returns to outlined when finished.
- [ ] On **Home**: tap the speaker icon to start reading, then tap it again mid-sentence. Confirm speech stops immediately and the icon returns to its outlined state.
- [ ] Repeat the speaker icon check on **Mga Gamit (Features)**, **Mga Alaala (Library)** (unlocked, both with saved items and empty/filtered if applicable), and **Profile**.
- [ ] Start reading on **Home** and switch to another tab; confirm reading stops immediately.
- [ ] Test with airplane mode enabled (`adb shell cmd connectivity airplane-mode enable`) to confirm offline TTS screen reading still works.
