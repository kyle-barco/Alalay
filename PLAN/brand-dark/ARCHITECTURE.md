# Brand + dark theme: architecture

| Piece | Where | Role |
|---|---|---|
| `AlalayColors` (ThemeExtension) | `lib/config/theme.dart` | Every colour that changes with the theme; `.light` and `.dark` were paired element by element from the Light/Dark SVGs. Read with `context.colors`. |
| `AlalayTheme` | `lib/config/theme.dart` | Constants that stay the same in both themes (accent `#FFCE3F`, `onAccent`, brand Ink/Gold/Paper, sizes, measured text theme), plus `light()` / `dark()` built by one `_build`. |
| `AlalayThemeMode` setting | `AppSettings.themeMode` → `SettingsController.setThemeMode` → `MaterialApp.themeMode` in `app.dart` | The model enum stays plain Dart; `app.dart` maps it to Flutter's `ThemeMode`. |
| `AlalayLogo` / `AlalayLogoPainter` | `lib/views/widgets/alalay_logo.dart` | Brand mark and wordmark in a 120×120 SVG coordinate box; also used by the icon generator. |
| `AlalayIcon` / `AlalayGlyph` | `lib/views/widgets/alalay_icons.dart` | 46 outline icons copied from the reference SVGs (24-unit paths, round caps). |
| `HeaderSurface`, `WaveClipper` | `lib/views/widgets/page_header.dart` | Shared header fill: gradient in light, flat with a `headerEdge` line in dark; the refs' exact bottom wave. |
| `LightSurface` | `lib/views/widgets/light_surface.dart` | Applies the light theme to content drawn on yellow, so its text stays ink in dark. |
| `MicBar` | `lib/views/widgets/mic_bar.dart` | "Pindutin para magsalita" bar (yellow in light, grey with a yellow disc in dark). |

Rule for yellow fills: text and icons on `AlalayTheme.accent` use `AlalayTheme.onAccent` (or `LightSurface`) in both themes. The second-rank yellow surfaces (user bubble, mic bar, "Magsalita" card) use `accentSoft` / `onAccentSoft`, which turn grey in dark.
