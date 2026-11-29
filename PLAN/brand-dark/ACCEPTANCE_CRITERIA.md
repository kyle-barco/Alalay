# Brand + dark theme: acceptance criteria

**Status:** Approved (with the plan, 2026-11-30). Requirement IDs R1–R7 are defined in [PRD.md](PRD.md).

| ID | Criterion | Evidence | State |
|---|---|---|---|
| R1 | `AlalayLogo` draws the brand SVG geometry (Baloo 2 ExtraBold "a", stroked i, two dots); tones reversed / ink / onGold / mono; wordmark; decorative; ignores text scale | `lib/views/widgets/alalay_logo.dart`, `test/views/brand_widgets_test.dart`, render vs the brand sheet | Met (render check) |
| R2 | Dark launcher icon, adaptive icon with monochrome layer, white notification icon, ink splash | `test/tool/brand_icons_test.dart` output in `android/app/src/main/res`, `mipmap-anydpi-v26/ic_launcher.xml`, `raw/keep.xml`, `values-v31` styles | Needs phone check |
| R3 | Theme mode system / light / dark, default system, stored in `settings.theme_mode` (schema v6), changed in Settings and shown in Profile | `app_settings_theme_test.dart`, `schema_migration_test.dart`, `settings_controller_test.dart`, `dark_theme_test.dart` | Met |
| R4 | Text tokens ≥7:1 in both themes (NF-05) | `test/config/theme_contrast_test.dart` | Met |
| R5 | In-scope screens match their Light and Dark PNGs | Render comparisons: Home, Features, Lai/LaiAsk, Profile, Settings, Setup start (see AI_HANDOFF for leftovers) | Partial |
| R6 | No overflow at 360×740 with 2.2× text in either theme | Existing 2.2× tests, `dark_theme_test.dart` | Met (tabs, Setup); needs phone check |
| R7 | Safety unchanged: Home, Lai and reminders unlocked; 911 button; Ulitin / Mas mabagal on alerts | No changes to lock scope or the urgent sheet; existing tests pass | Met |

## Definition of done
`flutter analyze` clean, `flutter test` passing, architecture test passing, phone check of icons, splash, notification icon, dark switch and 2.2× text.
