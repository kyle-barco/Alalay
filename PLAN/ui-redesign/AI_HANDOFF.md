# UI redesign v2: AI handoff

| | |
|---|---|
| **Status** | In Progress: built, check pending. Nothing committed |
| **Last updated** | 2026-11-29 |
| **Branch** | `feat/ui-redesign-v2` |

## Done
See IMPLEMENTATION_PLAN.md. `flutter analyze` clean; `flutter test` 397 passing, 1 skipped; architecture test passing.

## Decisions
- Default text scale 1.0 (was 1.3); theme text tokens are the reference sizes. Existing installs keep their saved scale.
- Setup order is now: language, phone, reading, listening, medicines, practice, family, voice check, permissions, consent, done. Consent is last (SU-06 still holds: Setup cannot finish without it). Numbers shown: phone 1 ... family 6, voice check and permissions 7, consent 8; language and done carry none.
- Lai: confirm-first stays. "Mali" on a saved memory asks for "Oo" before deleting. Lai's chat is in memory only (max 50 entries).
- The Urgent sheet keeps its red 911 button (safety). The refs have none; the sheet was already close to FamAlert.
- Alerts keep Ulitin / Mas mabagal and the voice-answer button (CC-02); the refs drop them.

## Not done (differences from the refs)
- Setup: bodies rebuilt (phone tiles with hints, white reading cards, Listen slider and 3-step pickers, medicines yes/no with purpose chips and 2x2 time grid, practice tiles, consent bullets with quiz and checkbox, Done with Lai bubble). Still different: no Main role pick (no role data), lock stays inside the phone step, voice check and permissions keep their old rows (no offline-pack install action), family step keeps its name fields, no +63 prefix or urgent switch.
- Basahin: no reading checklist, progress bar, thumbnail or "Sabihin" mic; BasahinAsk / MedLabel chat pages and PhotoFallback not built (need Q/A history, redaction and Firebase).
- Lai: LaiAsk has Oo / Hindi (no "Hindi ko po maalala"), no vibration line. Header says "Nakahanda", not "Online".
- Library: edit page has no "Sinabi ninyo kay Lai" quote card (the original words are not stored); MedEdit page not built (no `MedicineRepository.update`).
- Home: HomeSpeak (read the screen aloud) not built.
- Sanayin: free recall, not A/B/C; no pause screen between answers.
- Settings: no "Itsura ng app" (no dark theme). Profile: no barangay line.
- Urgent: no 12-second countdown, UrgentSeen, UrgentSent.
- Family-side screens (FamHome, FamPair, FamAddMed, FamilyMedOffer, PairCode): not built. Pamilya shows the saved contact and the urgent-alert switch, and says pairing is not built.
- Dark theme: not started.

## Next action
Phone check (fonts, tab bar, alerts at 1.0x and 2.2x, mic flows). Then the Setup bodies, then run `alalay-acceptance-check`.

## Validation
`flutter analyze` · `flutter test` · `flutter test test/architecture/` · `dart format lib/ test/` · `flutter test test/visual --dart-define=RENDER_OUT=<dir>` and compare with `assets/design-reference/png/Light/`.
