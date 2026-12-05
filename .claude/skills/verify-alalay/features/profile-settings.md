# Profile and Settings

The Profile tab shows the senior's name and quick rows for family, text size, Lai's voice, app theme, Library lock and terms. `Lahat ng setting` opens the full Settings screen (online AI switch, vibration, auto-save, practice time, family number, privacy).

## Sub-features

- `profile-summary` shows the name heading and the current value of each row.
- `profile-text-size` changes `Laki ng letra` (1.0 / 1.4 / 2.0×). It applies to the whole app.
- `profile-voice` changes `Boses ni Lai` (speed and tone).
- `profile-theme` changes `Itsura ng app` (follow the phone, light, dark).
- `profile-lock` sets `Lock ng Library` (`Walang lock`, `4-digit na PIN`, `Fingerprint`).
- `settings-all` opens `/settings` from `Lahat ng setting`.

## How to get to it (user POV)

- Tap the `Profile` tab.
- From there, tap `Lahat ng setting` for the full Settings screen.
- `Pamilya Wala pang kapamilya` opens the Pamilya screen.

## Driving it with Playwright MCP (web) and adb (Android)

Preconditions:

- Baseline state (name `Rosa`, text `Katamtaman`, voice `Katamtaman · katamtamang tono`, theme `Sundin ang phone`, `Walang lock`).

- **Open.** `await page.getByRole('button', { name: 'Profile', exact: true }).click()`. The tree shows heading `Rosa` and buttons `Pamilya Wala pang kapamilya`, `Laki ng letra. Katamtaman`, `Boses ni Lai. Katamtaman · katamtamang tono`, `Itsura ng app. Sundin ang phone`, `Lock ng Library. Walang lock`, `Terms at Privacy. Mababasa ang buong kasunduan` and `Lahat ng setting`. (Observed 2026-12-05.)
- **Text size (not yet run).** Tap `Laki ng letra. Katamtaman`, pick the largest size, and confirm. The row value changes. Take a screenshot of Home and Lai at that size and look for clipped or overflowing text. After `reopen.js` the size persists.
- **Theme (not yet run).** Change `Itsura ng app` to dark. The screenshot background turns dark. After `reopen.js` it persists.
- **All settings (not yet run).** Tap `Lahat ng setting`. Expect heading `Mga setting` and rows including `Gamitin ang online AI` and `Vibrate sa bawat sagot`.
- **Proof.** ARIA tree and screenshot before and after each change, plus one after `reopen.js`.
- **Android.** Same labels. Vibration can be felt only on a phone, so it is **not verified on web**.

## Gotchas

- Text size multiplies with the browser zoom. Keep the viewport at 390×844 and browser zoom at 100% so screenshots compare.
- Switching on `Gamitin ang online AI` changes nothing unless the build has a Gemini key. Doctor reports whether it does.
- Row labels contain their current value. After a change the accessible name changes too (`Laki ng letra. Malaki`), so look the row up again by regex (`/^Laki ng letra/`).
- Only `profile-summary` has been observed so far. Correct the labels in the "not yet run" steps on the first run.
