# 2026-12-06 · Setup: PIN step, text sizes, "Magpatuloy" (tier S)

PRD IDs: SU-02 (reading check), SE-01 (Settings), NF-07 (large text). Lock rules unchanged (CLAUDE.md privacy rules 4 and 6).

## What changed and why (from the user's phone check)
- The welcome (Wika) screen's button says **Magpatuloy** (`StringsFil.ctaContinue`). Numbered steps keep **Susunod** (`ctaNext`).
- **May kahati po** shows the two PIN fields at once. The "PIN lang" card and the separate "I-save" button are gone. **Magpatuloy saves the PIN**, and a bad or mismatched PIN keeps the senior on the step and speaks the error. Fingerprint is an optional card under the fields; the PIN is still required.
- **Ako lang po** deletes the PIN right away (`SetupController.setSharedPhone(false)` → `LockService.clearPin`).
- Text-field labels were dark-on-dark once they floated. `inputDecorationTheme` now sets `labelStyle` (`inkMuted`) and `floatingLabelStyle` (`ink`), which fixes every text field.
- Text sizes are now **1.0 / 1.2 / 1.4**, plus **2.0** (`AppSettings.emergencyTextSize`) for a senior who barely sees. The emergency size waits for an inline Oo/Hindi `ConfirmCard`, spoken as `ReplyTemplates.largestTextConfirm`, in Setup and in Settings. In Setup the card scrolls itself into view. It uses `FeedbackPattern.confirm`, not `urgent`: the safety skill keeps the long urgent buzz for real alerts.
- `ReplyTemplates.setupLock` now explains the lock and asks for the PIN in one line. `setupPinPrompt` is removed. The verify-alalay scripts tap `Magpatuloy` on the welcome screen only. `maxTextSize` stays 2.2. Older saved values map to the nearest size via `nearestPreset`.

## Verified
- `flutter analyze`: no issues. `flutter test`: 549 passed (2 skipped).
- Rendered the Setup reading step (Light).

## Open
- [ ] Phone check: shared → PIN → Magpatuloy; back → Ako lang po → PIN gone; labels visible in light and dark; 4th size → Oo/Hindi in Setup and Settings (the 4th size was removed on 2026-12-07; see [three text sizes](2026-12-07-three-text-sizes.md)).
