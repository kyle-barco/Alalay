# Library

The Library tab lists everything the senior has saved, grouped by day, with category filters, a text and voice search, and an edit screen for each row. It can be locked with a PIN or fingerprint. Home, Lai and reminders are never locked.

## Sub-features

- `library-list` shows saved memories under day headings (`Ngayon`, ...).
- `library-filter` narrows by chip: `Lahat`, `Gamit`, `Gamot`, `Bahay`, `Usapan`, `Personal`, `Dokumento`.
- `library-search` filters by typed text (`Hanapin ang itinala`) or by voice (`Hanapin gamit ang boses`).
- `library-edit` opens a row (`... Baguhin`) on the memory edit screen. Changes go through a repeat-back confirmation.
- `library-lock` asks for a PIN or fingerprint when a lock is set, and locks again when the tab is left or the app is backgrounded.

## How to get to it (user POV)

- Tap the `Library` tab.
- From Lai, a save shows up here (see [lai-save-recall.md](./lai-save-recall.md)).
- Set the lock from Profile → `Lock ng Library` (see [profile-settings.md](./profile-settings.md)).

## Driving it with Playwright MCP (web) and adb (Android)

Preconditions:

- Baseline state plus one saved memory. Run the `lai-save` steps first, so a `Salamin` row exists.

- **Open.** `await page.getByRole('button', { name: 'Library', exact: true }).click()`. The tree has heading `Library`, text `Sa phone lang ninyo naka-save.`, textbox `Hanapin ang itinala`, the seven chips, and the row button `Salamin. ibabaw ng ref · <time>. Gamit. Baguhin`.
- **Filter (not yet run).** Tap `Gamot`; the `Salamin` row should disappear. Tap `Gamit`; it should come back.
- **Search (not yet run).** `page.getByRole('textbox', { name: 'Hanapin ang itinala' }).fill('salamin')` should keep the row. `fill('payong')` should show an empty state.
- **Edit (not yet run).** Tap the row button. The memory edit screen opens with the item and place. Record its labels here on the first run.
- **Lock (not yet run).** Set a 4-digit PIN from Profile → `Lock ng Library`, switch to another tab, then back to `Library`. Expect `Naka-lock` and a PIN pad, and that Home and Lai still open with no PIN.
- **Proof.** ARIA tree and screenshot before and after each action (`library-filter.gamot`, `library-search.typed`, ...).
- **Android.** Same labels. Fingerprint unlock needs a phone or an emulator with a registered fingerprint (`adb -e emu finger touch 1`).

## Gotchas

- The lock relocks when the tab changes and when the app goes to the background. A test that switches tabs mid-flow will see the lock again.
- `Hanapin gamit ang boses` needs the mic, so it is **not verified on web**.
- Fingerprint is not available on web; only the PIN path can be driven there.
- Only `library-list` has been observed so far (2026-12-05). Every step marked "not yet run" uses labels from the UI tree or the strings file. Correct them on the first run.
