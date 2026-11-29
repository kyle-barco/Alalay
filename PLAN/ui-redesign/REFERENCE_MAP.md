# UI redesign: reference map

Source: `assets/design-reference/{Light,Dark}/*.svg` (55 screens x 2 themes, 390x844). PNG renders in `assets/design-reference/png/`. Only the Light set is used; there is no dark theme yet.

Status: **done** = matches the ref in a render check; **partial** = see AI_HANDOFF.md; **no** = not built.

| Reference | Flutter target | Status |
|---|---|---|
| Home | `home_screen.dart`, `home_header.dart` | done |
| HomeSpeak | `home_screen.dart` | no (needs read-aloud state) |
| TabBar, Main (tab bar) | `main_shell.dart` | done |
| Features | `features_screen.dart`, `feature_row.dart` | done |
| Lai, LaiGuard, LaiSaved, LaiListen | `lai_screen.dart` | done |
| LaiAsk, LaiRecall | `lai_screen.dart` | partial (2 options) |
| Scan, Reading | `basahin_screen.dart` | partial |
| BasahinRead, DateFound | `basahin_screen.dart` (`_Showing`, `_DateSheet`) | partial / done |
| BasahinAsk, MedLabel, PhotoFallback | none | no |
| AlertMed, AlertHome, AlertDate | `paalala_screen.dart` | done |
| PaalalaList | `paalala_screen.dart` (`_Upcoming`) | done |
| LibHistory | `kasaysayan_screen.dart` | done (Babala and Na-scan tabs are empty states) |
| Library, Lock | `library_screen.dart`, `lock_gate.dart` | done (Lock keeps its backspace key) |
| MemoryEdit | `memory_edit_screen.dart` | partial (no quote card) |
| MedEdit | none | no |
| Profile, Settings | `profile_screen.dart`, `settings_screen.dart` | done (no "Itsura ng app") |
| Main (Setup start), Setup* | `setup_screen.dart`, `setup_steps.dart` | mostly done |
| PracticeStart, PracticeQ, PracticeRight, PracticeMiss, PracticeDone | `sanayin_screen.dart` | partial (free recall) |
| UrgentAsk, FamAlert | `urgent_alert_sheet.dart` | unchanged (already close; 911 button kept) |
| UrgentSeen, UrgentSent | none | no |
| Pamilya | `pamilya_screen.dart` | partial (real data only) |
| FamHome, FamPair, FamAddMed, FamilyMedOffer, PairCode | none | no (family app side; no backend) |

## Shared pieces
Theme (`AlalayTheme.light()`, Poppins), `PageHeader` / `HeaderDisc`, `AlalayLogo`, `LaiIcon`, `ListCard`, `ListRow`, `TagPill`, `PillChip`, `PillSegments`, chat widgets in `chat_bubbles.dart`, `StackedAnswers` in `confirm_card.dart`.
