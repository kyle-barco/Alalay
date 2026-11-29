# Brand logo + exact Light/Dark design copy: PRD

| | |
|---|---|
| **Status** | Approved (plan approved by the user, 2026-11-30) |
| **Tier** | L + data |
| **Branch** | `feat/brand-dark` (off `feat/ui-redesign-v2`) |

## Context
The user supplied the final brand sheet (logo SVG + PNG: "ai" mark and "alalai" wordmark in Baloo 2 ExtraBold, Ink #111111, Gold #F5B300, Paper #FFFFFF, dark and gold app icons). They asked for:
- the app to copy `assets/design-reference/Light` and `Dark` exactly;
- an audit using the ui-taste and ios-design skills.

Text size stays the user's choice from Setup (global `textScaler`). Designs are copied at 1.0× and must still fit at 2.2×.

**Approval:** this is Tier L (theme, a schema column, about 30 view files). Approving this plan approves the PRD and acceptance criteria below. They are copied into `PLAN/brand-dark/` as **Approved**.

---

## Audit (read-only, done 2026-11-30)

### Coverage
- **Renders:** 20 screens from `flutter test test/visual` at 390×844, 1.0× text, light theme only (no dark theme exists). Captures are in `C:\Users\claud\AppData\Local\Temp\claude\781f0c9c21296cc9\c589f151-91a5-4fac-a237-c196ff53fb73\scratchpad\audit\`.
- **Compared** with `png/Light/*`: Home, Lai, LaiAsk, Features, Profile, Setup start (Main).
- **Source checks:** theme.dart, page_header.dart, alalay_logo.dart, strings_fil.dart, and the colour-token usage counts.
- **Not covered:**
  - No Android device or emulator (`adb` is not installed). These are host-rendered Flutter frames, not native-device evidence.
  - TalkBack, gestures, keyboard, 2.2× text and the Dark comparisons were not run (there is no dark theme to render).
  - The ios-design rules were applied only where they hold on Android: hierarchy, touch targets, contrast, text scale. iOS navigation and HIG rules do not apply to this Android-only app.

### Findings (P0 blocks a task · P1 materially impairs use or fidelity · P2 friction · P3 polish)

| # | P | Where | Evidence | Fix |
|---|---|---|---|---|
| 1 | P1 | Mga Gamit hint, [strings_fil.dart:28](lib/utils/strings_fil.dart#L28) | Render shows `201cLai, buksan ang Paalala.201d`: the `\u` escapes were lost | Use real curly quotes “ ” |
| 2 | P1 | Dark theme, all 55 Dark refs | No dark theme and no "Itsura ng app" setting; Settings-Light and Profile-Light both show it | Steps 3–4 |
| 3 | P1 | Icons on every screen | Refs use thin outline icons (stroke ≈1.9 svg units ≈ 2.5 dp; round speech-bubble Lai mark; outline home/book/grid/user/volume/bell/target/chevron). Renders use filled Material icons (`menu_book`, filled volume, square chat bubble, heavy chevrons) | Step 5: `AlalayIcons` drawn from the reference SVG paths |
| 4 | P1 | Logo: Home header, Setup start, Setup done | Poppins 'a' plus a rectangle stem, not the brand mark; gold is #FFCE3F, not #F5B300 | Step 1 |
| 5 | P1 | Type scale, systemic | Ref text is about 10–15% larger than the render. Card title "Basahin" ≈22 vs ≈19; card subtitle ≈15 vs 13; Lai bubble ≈19 vs 16; header heading ≈30 regular vs ≈26 semibold; header subtitle ≈15 vs 13. The SVG viewBox is 293.04×633.12 drawn at 390×844 (×1.331), so some earlier measurements were probably taken in svg units | Step 6: re-measure from glyph bounds ×1.331 and update the `textTheme` tokens |
| 6 | P1 | `PageHeader`, all tabs | Header too short. Features: ref curve ends at ≈190, render ≈145. Profile: ≈185 vs 150. Lai: ≈100 vs 80. Title row ref y≈45 with a 48 dp disc; Lai title ≈20 vs 15. Content x = 24 in the ref vs 20 | Step 6: header metrics from the SVG; wave path copied from the SVG |
| 7 | P2 | Lai answers (LaiAsk) | Ref answer buttons are indented to the bubble column (x≈70), ≈56 tall, with no ✕ icon on "Hindi pa". Render is full width with ✕ | `StackedAnswers` gets an `indent` option; drop the Hindi icon |
| 8 | P2 | Lai mic bar, Home/Features cards | Ref mic button has the icon on the left with text after it; render centres both. Ref card icon disc ≈72 (Features), render 52 | Token updates in step 6 |
| 9 | P2 | Profile header | Ref shows an initials avatar ("RM") with the name and a second line; render shows a person icon and "Profile". The initials can come from `seniorName` (no new data) | Build an initials disc when `seniorName` is set; keep the icon otherwise |
| 10 | P2 | Header subtitle contrast | `onDarkMuted` #BEBEBE on gradient #484848 ≈ 4.9:1, below NF-05's 7:1 for captions | Lighten it to ≥7:1 against the lightest gradient stop (check against the ref) |
| 11 | P3 | Tab bar | Ref Lai FAB has a white ring and sits higher; tab icons at y≈785 vs 793 | Step 6 |
| 12 | P3 | App name | `StringsFil.appName = 'AlalAi'`; the brand writes "alalai". Leave as is unless the user asks (it is also the Android label) | — |

**Data-only differences (not defects):** Home and Lai show empty states because the test data has no name, reminders or chat. Refs that need unbuilt features stay out of scope (see Scope).

**What works and should stay:** 64 dp targets, `Semantics` on header discs, decorative logo excluded from semantics, the header text-scale clamp so content stays on screen, and the yellow/ink contrast (≈13:1).

---

## Scope
In scope:
1. Brand logo.
2. Launcher, adaptive, monochrome and notification icons, plus the splash screen.
3. Dark theme with an "Itsura ng app" setting.
4. Audit findings 1, 3–11.
5. A fidelity pass of every built screen against its Light **and** Dark SVG.

Out of scope (need features or a server):
- Fam*, PairCode, UrgentSeen/Sent
- BasahinAsk, MedLabel, PhotoFallback
- MedEdit, HomeSpeak
- A/B/C practice, the Main role pick
- The Lai third answer "Hindi ko po maalala" and the barangay line (no data)

UI colours follow the screen SVGs (accent #FFCE3F). The brand Gold, Ink and Paper are used exactly in the logo, icons and splash.

## Requirements (PRD + acceptance)
- **R1 Logo:** `AlalayLogo` reproduces the brand SVG geometry within 1 px at 56 px.
  - Tones: `reversed` (white 'a', gold i), `ink`, `mono`.
  - Wordmark variant "alala" + the i mark.
  - Decorative and not affected by `textScaler`.
- **R2 Icons:** dark launcher icon, adaptive icon (Ink background, foreground, monochrome), white notification silhouette, Ink splash with the mark.
- **R3 Theme mode:** system / light / dark, default system, stored in `settings.theme_mode` (schema v6, data kept), changed in Settings. Cites SE-01. ASSUMPTION: no PRD ID exists for a dark theme.
- **R4 Contrast:** caption and body text ≥7:1 in both themes (NF-05), checked by a token-pair test.
- **R5 Fidelity:** each in-scope screen at 390×844 matches its PNG in both themes: layout, icon style, type size and weight, colour. Leftover differences are listed in AI_HANDOFF.
- **R6 Text scale:** no overflow at 360×740 with 2.2× text in either theme (SU-02, SE-01).
- **R7 Safety unchanged:** Home, Lai and reminders are never locked. The 911 button stays. Ulitin / Mas mabagal stay on alerts.

## Implementation

### 1. Logo
- Get Baloo 2 from google/fonts (`ofl/baloo2/Baloo2[wght].ttf`) into the scratchpad.
  - In a scratchpad venv, use `fontTools` to fix it at wght=800 and subset it to `a l`.
  - Save it as `assets/fonts/Baloo2-ExtraBold-logo.ttf` plus `Baloo2-OFL.txt`, family `Baloo2Logo` in [pubspec.yaml](pubspec.yaml).
  - Fallback: the variable font with `FontVariation('wght', 800)`.
- New `lib/views/widgets/alalay_logo_painter.dart`, a `CustomPainter` in the brand SVG's 120×120 box:
  - 'a' at 115 px, right-aligned at x=81.52, baseline y=104.
  - i group: `scale 1.0268, translate(5.3, −8.95)`.
    - Stroke `M86 104 V84 Q86 62 72 60`, width 15.68, round caps and joins.
    - Circles (62, 37) r 11 and (73, 28) r 6.
  - Colours are passed in.
- Wordmark: "alala" at size F, then the i group scaled F/112, placed using the sheet's offsets (348.467 − 219.35 at F=84). Tune it against the brand PNG.
- Rewrite [alalay_logo.dart](lib/views/widgets/alalay_logo.dart) on the painter, keeping the call sites ([home_header.dart](lib/views/widgets/home_header.dart), [setup_screen.dart:129](lib/views/screens/setup/setup_screen.dart#L129)). On Setup start: centre the logo with the tagline under it, as in Main-Light.
- Tokens: `brandInk`, `brandGold` (replaces `logoDot`), `brandPaper`.

### 2. Icons + splash (generated by Flutter, no new dependency)
- New `test/tool/brand_icons_test.dart`, tagged `tool`. It writes PNGs only when `--dart-define=ICON_OUT=android/app/src/main/res` is set, loading fonts like [render_test.dart](test/visual/render_test.dart) does.
- Output files:
  - `mipmap-*/ic_launcher.png` (48–192)
  - `drawable-*/ic_launcher_foreground.png` (108 dp, 66 dp safe zone)
  - `drawable-*/ic_launcher_monochrome.png`
  - `drawable-*/ic_stat_alalai.png` (24 dp, white)
- Add `mipmap-anydpi-v26/ic_launcher.xml` and `values/colors.xml`.
- Add `res/raw/keep.xml` (`tools:keep="@drawable/ic_stat_alalai"`) so R8 does not strip it.
- [notification_service.dart:104](lib/services/notification_service.dart#L104): use `'@drawable/ic_stat_alalai'`.
- `launch_background.xml` (both copies): Ink with the centred foreground. Add `values-v31/` and `values-night-v31/styles.xml` with the splash background #111111 and the icon.

### 3. Theme-mode setting
- [app_settings.dart](lib/models/app_settings.dart): `enum AppThemeMode { system, light, dark }` with `dbValue` (the `AppLanguage` pattern). Add it to the constructor, `copyWith`, `toMap` and `fromMap` (unknown values fall back to system).
- [schema.dart](lib/services/database/schema.dart): v6, `theme_mode TEXT NOT NULL DEFAULT 'system'`, migration with `ALTER TABLE`. Update DATA_MODEL.md.
- `SettingsController.setThemeMode` with `safeNotify`, catching I/O errors with a `ReplyTemplates` reply.
- [app.dart](lib/app.dart): `theme`, `darkTheme`, and `themeMode` mapped from `AppThemeMode`.
- Settings: "Itsura ng app" `PillSegments` (Sistema / Maliwanag / Madilim) plus the helper line. Profile: an "Itsura ng app" row (moon icon, value line), as in Profile-Light. Strings go in `StringsFil`.

### 4. Theme-aware colours
- `AlalayColors extends ThemeExtension` in theme.dart, with one field for each colour token now used in views. Provide `.light` (today's values) and `.dark`. Dark values measured: background #18191A, surface #242526, card #3A3B3C, ink #E4E6EB, muted #C4C7CC / #BDC0C5; take the rest from the Dark SVG fills.
- Add `extension on BuildContext { AlalayColors get colors }`.
- Accent, brand colours, highlight, sizes and `onColor()` stay static.
- Split `light()` into a shared `_build(AlalayColors, Brightness)`, used by `light()` and `dark()`.
- Move about 240 `AlalayTheme.<colour>` uses in about 30 view files to `context.colors.<colour>`. Painters and clippers get their colours as parameters. Delete the old static colour constants at the end, so that `grep` finds 0 left in `lib/views`.

### 5. Outline icon set (finding 3)
- New `lib/views/widgets/alalay_icons.dart`:
  - `AlalayIcon(AlalayGlyph g, {size, color})` draws stroked paths. Stroke ≈ 1.9/24 of the box, round caps and joins.
  - Paths are copied from the reference SVGs. They are Cairo exports using only `M L C Z`; translate them into `Path` calls in a const table.
  - Glyphs: home, library/book, grid, user, volume, mic, camera, bell, target, chevron right and left, pill/medicine, lock, shield, text-size, moon, users, check, Lai speech bubble with waveform.
- Replace the Material `Icons.*` used in these places: the tab bar, `PageHeader`/`HeaderDisc` (which accepts an `AlalayGlyph`), `HomeActionCard`, `FeatureRow`, `ListRow`, `LaiIcon`, Profile, the Lai mic bar.
- Material icons stay in places with no matching ref glyph.

### 6. Type, layout metrics and fidelity pass (findings 5–11)
- Re-measure from the SVGs: glyph bounds in svg units ×1.331 for each text role. Update the `textTheme` sizes and weights. Header heading weight goes to regular (400).
- New tokens: header heights, content gutter 24, disc sizes, Lai bubble text, answer-button height 56 and indent, tab bar offsets.
- `WaveClipper`: copy the bottom curve from the Features SVG path, normalised to width.
- Fix finding 1 (curly quotes), finding 7 (`StackedAnswers(indent:)`, no ✕ on Hindi), finding 8 (mic bar icon on the left), finding 9 (initials avatar), finding 10 (muted-on-dark contrast).
- Extend [render_test.dart](test/visual/render_test.dart):
  - a theme option, writing `<Screen>-Light.png` and `<Screen>-Dark.png`;
  - load Baloo;
  - add the missing screens: Settings, Paalala list and alert, Library lock, Sanayin start, Basahin scan.
- Compare each in-scope REFERENCE_MAP row with its Light and Dark PNG, in batches: shell + Home → Lai → Basahin → Paalala → Library/Lock/MemoryEdit → Profile/Settings → Setup → Sanayin → Urgent/Pamilya. Fix, re-render, and add a "Dark" column to REFERENCE_MAP.

### 7. Tests
- `AppThemeMode` round trip and fallback; v5→v6 migration keeps rows; `setThemeMode` persists and handles failure.
- `AlalayLogo` tones at 16, 24, 36 and 56 px with no overflow and excluded from semantics; `AlalayIcon` paints every glyph.
- The Settings segment switches the theme. `pumpAlalay(themeMode:)` runs Home, Lai, the Paalala alert, Settings and Setup start in dark at 360×740 with 2.2× text.
- Contrast test over the text/background token pairs in both `AlalayColors` sets (≥7:1).
- A strings test fails on a literal `201c` / `201d` in `StringsFil` or `ReplyTemplates`.

## Verification
1. `dart format lib/ test/`, `flutter analyze`, `flutter test`, `flutter test test/architecture/`.
2. `flutter test test/visual --dart-define=RENDER_OUT=<scratch>/renders`. Inspect every Light and Dark render against its PNG. Write the ui-taste `visual-evidence.json` (platform `android`; the comparison target is the ref PNG; sources and captures with SHA-256), and run `scripts/verify-visual-evidence.mjs` if Node is available. Native-device checks stay `blocked` until the phone run.
3. `flutter test test/tool --dart-define=ICON_OUT=android/app/src/main/res`. Inspect the icons next to the brand sheet.
4. Grep: no colour constants or `Color(0x` in `lib/views`, no inline strings, no `DateTime.now()`.
5. `flutter build apk --debug` for the user's phone check: launcher and themed icon, splash, notification icon, system dark switch, 2.2× text, and TalkBack on Home, Lai and alerts.
6. Update `PLAN/brand-dark/` (IMPLEMENTATION_PLAN, AI_HANDOFF), the `PLAN/README.md` status, and CLAUDE.md (schema v6, `AlalayColors`, `AlalayIcon`). Run `alalay-acceptance-check`, then stop for the phone check.
