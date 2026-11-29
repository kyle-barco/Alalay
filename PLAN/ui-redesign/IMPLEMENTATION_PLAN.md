# UI redesign v2: implementation plan

Status: **In Progress, built, check pending.** Branch `feat/ui-redesign-v2`, uncommitted.

- [x] Phase 1: Poppins, theme tokens, default scale 1.0, schema v5, shared widgets (`AlalayLogo`, `LaiIcon`, `ListRow`, `TagPill`, `PillChip`, `PillSegments`, `ListCard`, chat widgets)
- [x] Phase 2: Home, Features, tab bar, Lai, Library, Profile, Basahin, alerts, Setup shell, Sanayin restyled
- [x] Phase 3: controller pieces (Home practice card and Features lines, Lai chat history / undo / cancel, Library search / filter / day sections / voice search, Settings presets, Basahin title / A+ / date sheet, Sanayin progress, Setup order and numbering)
- [x] Phase 4: Paalala list, Kasaysayan, Settings, Memory edit
- [~] Phase 5: Pamilya built with real data only. Family-side screens and UrgentSeen/Sent not built (no backend; they would be false claims)
- [x] Setup step bodies rebuilt to the refs (still open: Main role pick, Lock as its own screen, Ready rows with I-install, family +63 and urgent switch)
- [ ] Dark theme
- [ ] Phone check

Visual check: `flutter test test/visual --dart-define=RENDER_OUT=<dir>` writes PNGs at 390x844 (opt-in).
