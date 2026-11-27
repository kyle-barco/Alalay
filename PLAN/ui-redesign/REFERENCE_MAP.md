# UI redesign: reference map

Source: `assets/design-reference/{Light,Dark}/*.svg` (55 screens x 2 themes, 390x844). PNG renders: `assets/design-reference/png/` (contact sheets in `png/sheets/`). Re-render with headless Edge if the SVGs change.

## Visual language (from the references)
- Charcoal wavy header (gradient #484848 to #151515) holding back button, title, big heading, subtitle. Cream page (#FFFBF6) below.
- One accent: yellow (#FFCE3F) for primary buttons, selected rows/chips, Lai FAB, user chat bubbles. Text on yellow is ink.
- Beige cards (#F5EEE5), pill buttons/chips (radius 28), 2px ink border on selected options with a filled check.
- Alerts (Paalala/Urgent/Alert*): full-bleed dark screen, yellow frame, big white question, yellow "Oo" + outlined "Hindi pa"/"Mamaya na".
- Five-tab bar with raised yellow Lai FAB (already built in `main_shell.dart`).
- Setup: header with 8-segment progress ("Hakbang n sa 8"), option cards, one yellow CTA pinned at the bottom.

## Mapping
| Reference | Flutter target | Status |
|---|---|---|
| Home, HomeSpeak | `home_screen.dart`, `home_header.dart`, `home_action_card.dart` | done (earlier work) |
| TabBar, Main | `main_shell.dart` | done (earlier work) |
| Lai, LaiAsk, LaiListen | `lai_screen.dart` | done (chat bubbles, reversed list, dark listening view) |
| LaiGuard, LaiRecall, LaiSaved | `lai_screen.dart` | not yet: needs a message history the controller doesn't keep |
| Features | `features_screen.dart` | done |
| Scan, Reading, BasahinRead | `basahin_screen.dart` | done |
| BasahinAsk, PhotoFallback, DateFound (sheet) | `basahin_screen.dart` | partial: date offer uses `PinnedConfirm`, not a bottom sheet |
| AlertMed/AlertHome/AlertDate | `paalala_screen.dart` | done |
| PaalalaList, LibHistory | paalala list (no screen yet) | later |
| Library, Lock | `library_screen.dart`, `lock_gate.dart` | done (no search bar or filter chips: the controller has no search) |
| MemoryEdit, MedEdit, MedLabel | edit dialog in `library_screen.dart` | not yet: still an AlertDialog |
| Profile | `profile_screen.dart` | restyled (header, pills, cards); not the list-row layout of the ref |
| Settings | `profile_screen.dart` | not yet: segmented controls not wired |
| Setup* | `setup_screen.dart`, `setup_steps.dart` (`OptionTile`) | done: header, step dashes, option tiles, one CTA |
| PracticeStart/Q/Done | `sanayin_screen.dart` | done; Q is typed/spoken, not A/B/C (the controller asks free recall) |
| UrgentAsk/FamAlert | `urgent_alert_sheet.dart` | done (dark sheet) |
| UrgentSeen/UrgentSent | — | Sprint 2 (family messaging) |
| Fam*, Pamilya, PairCode, FamilyMedOffer | Sprint 2 (`/pamilya` is a ComingSoonScreen) | out of scope |

## Shared pieces
- Theme (`AlalayTheme.light()`): pill buttons, yellow primary fill, borderless beige cards and inputs, segmented/chip themes, 26 dp button icons.
- New widgets: `PageHeader` + `HeaderDisc` + `WaveClipper` (page_header.dart), `FeatureRow`, `OptionTile`, `UserBubble` + `LaiAvatar` (chat_bubbles.dart), `PillButton` (caption_view.dart).
- Restyled: `CaptionView` (beige bubble; `onDark` for alerts), `ConfirmCard`/`PinnedConfirm`, `LockGate` (keypad), `IconDisc` soft, `UrgentAlertSheet`, `HighlightedText` colours.
- Reused unchanged: `HomeHeader`, `HomeActionCard`, `BigActionButton`.

## Visual check
Screens can be rendered to PNG from a throwaway widget test that loads Roboto and MaterialIcons from `flutter/bin/cache/artifacts/material_fonts` and uses `matchesGoldenFile(Uri.file(...))` with `--update-goldens`. Button labels show as boxes there (theme button text has no font family); on a device they use the system font.

## Known gaps
- Font: references use a geometric sans (Poppins-like). No font is bundled; the app keeps the Material default until a font file is added.
- Dark theme: references exist for every screen, but the app has only `AlalayTheme.light()`. Not in this pass.
