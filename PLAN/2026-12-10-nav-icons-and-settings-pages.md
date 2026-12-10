# 2026-12-10 · Magsalita/Lai icon swap + one page per Settings row (tier S)

| Status | Last updated | PRD IDs |
|---|---|---|
| **Draft** (waiting for user approval) | 2026-12-10 | HO-01, CH-01, SE-01, SE-02 |

Tier S: views + routes only. No model, repository, service, controller or schema change. No new settings and no new strings beyond page titles that already exist in `StringsFil`.

## Discovery

### 1. Icons
- **Bottom bar:** [main_shell.dart](../lib/views/screens/shell/main_shell.dart) `_TabBar`. The five tabs are Home, Library, **Lai**, Gamit, Profile. There is **no "Magsalita" tab**.
  - The Lai slot draws no icon of its own (`_TabButton` returns `null` for `isLai`; the `AlalayGlyph.lai` entry in `_tabs` is never drawn).
  - Its icon is the raised round button, `_FabGlyph`: **Lai's face (`AlalayGlyph.lai`) on every other tab**, `mic` on the Lai page, `arrowUp` while pulled.
- **"Magsalita":** the second Home action card in [home_screen.dart](../lib/views/screens/home/home_screen.dart), drawn with `AlalayGlyph.mic`. Tapping it selects the Lai tab (HO-01).
- So on Home the user sees **Magsalita = mic** and **Lai button = Lai's face**.
- **Proposed swap:**
  - Magsalita card → `AlalayGlyph.lai`.
  - Lai button on the other tabs → `AlalayGlyph.mic`. It stays `mic` on the Lai page and `arrowUp` while pulled.
- Labels, `onPressed`/`onTap`, long-press and pull stay exactly as they are.

### 2. Settings rows and why they all open the same page
The Settings list a senior sees is on **Profile** ([profile_screen.dart](../lib/views/screens/profile/profile_screen.dart)).
- **Root cause:** every row's `onTap` is the same local `openSettings()`, which does `pushNamed(AppRoutes.settings)`, and `AppRoutes` maps `/settings` to the single long `SettingsScreen`. No row passes a section, and no per-section route exists.

| Profile row (existing) | Today | Proposed destination | Controls (all existing) | Storage |
|---|---|---|---|---|
| Pamilya | `/pamilya` | unchanged | n/a | n/a |
| Laki ng letra | `/settings` | **new** `/settings/text` → `TextSizeSettingsScreen` | 3-way "A" picker → `ProfileController.setTextPreset` | `AppSettings.textScale` via `SettingsController` |
| Boses ni Lai | `/settings` | **new** `/settings/voice` → `VoiceSettingsScreen` | speed + tone pickers → `setRatePreset` / `setPitchPreset` (TTS used by Lai and Magsalita) | `ttsRate`, `ttsPitch` |
| Itsura ng app | `/settings` | **new** `/settings/theme` → `ThemeSettingsScreen` | theme picker + hint → `setThemeMode` | `themeMode` |
| Lock ng Library | `/settings` (which has **no** lock control) | **new** `/settings/lock` → `LockSettingsScreen` | `LockGate` while locked, then the existing `PhoneLockTaskBody` (own/shared phone, PIN, fingerprint) with an I-save button → `SetupTaskController.open/finish(SetupTask.phoneLock)` | `sharedPhone`, `lockMethod`, PIN in Keystore via `LockService` |
| Terms at Privacy | `/settings` | **new** `/settings/privacy` → `PrivacySettingsScreen` | the full consent text (`StringsFil.consentBody`), read-only | n/a |
| Lahat ng setting | `/settings` | unchanged: the full `SettingsScreen` (vibration, auto-save, online AI, offline model, practice time, family number, Burahin lahat, version) | unchanged | unchanged |

- Pamilya's "add in Settings" link keeps `/settings`, where the family number lives.
- Pages that already exist: `SettingsScreen`, `PamilyaScreen`, `PhoneLockTaskBody`, `LockGate`.
- Pages to create: the 5 small screens above, all in one new file, `views/screens/settings/settings_pages.dart`.

### Reuse, so the full screen and the new pages can't drift
- **Move out of `SettingsScreen` into `views/screens/settings/settings_sections.dart`:**
  - `TextSizePicker`
  - `VoicePickers`
  - `ThemePicker`
  - `ConsentText`
- `SettingsScreen` then uses those widgets in place of its inline code. Its look and behaviour don't change.
- Every page uses `PageHeader` (title + back disc), the same gutters and the same typography.
- System back is the normal `MaterialPageRoute` pop, back to Profile.
- The Lock page relocks on dispose and on app pause, the same way `SettingsScreen` does.

> ASSUMPTION: "back to the main Settings screen" means back to **Profile**, because Profile is where the Settings rows live. The full "Lahat ng setting" page stays as it is and is not turned into a menu.

> ASSUMPTION: changing the lock from Profile must pass the existing PIN/fingerprint gate first (CLAUDE.md lock rules). Saving reuses `SetupTaskController.finish`, which also marks the Home "phone lock" card done. That is correct, because the lock is now set.

## Tasks
- [ ] 1.1 Swap the glyphs: `home_screen.dart` (Magsalita card) and `main_shell.dart` (`_FabGlyph` default, plus the unused `_tabs` Lai entry for consistency)
- [ ] 1.2 Extract the section widgets; `SettingsScreen` uses them (no visual change)
- [ ] 1.3 Add the 5 pages and 5 routes in `AppRoutes`; update the CLAUDE.md route list
- [ ] 1.4 Profile rows push their own route
- [ ] 1.5 Tests:
  - each Profile row opens its own page with its own title and controls;
  - a changed value persists after going back and reopening;
  - back returns to Profile;
  - the Lock page shows `LockGate` when locked;
  - the Home Magsalita card shows the `lai` glyph and the Lai button shows `mic`;
  - both still navigate to the Lai tab.
- [ ] 1.6 `dart format lib/ test/`, `flutter analyze`, `flutter test`
- [ ] 1.7 Phone check (user)

## Verified
_(filled after implementation)_
