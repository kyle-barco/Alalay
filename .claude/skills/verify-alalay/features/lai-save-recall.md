# Lai: save and recall

The senior tells Lai where they put something ("Tandaan mo, nasa ibabaw ng ref ang salamin ko."). Lai repeats it back and asks `Tama po ba?`. On `Oo` it saves the memory on the phone. Later, "Nasaan ang salamin ko?" gets the saved place and the time it was saved. The chat history and the memory survive restarting the app, and the memory shows in the Library.

## Sub-features

- `lai-save` turns a "Tandaan mo ..." sentence into a repeat-back confirmation, then saves on `Oo`.
- `lai-save-cancel` discards it on `Hindi`.
- `lai-recall` answers "Nasaan ang ...?" from saved memories.
- `lai-history` keeps the chat (newest 100 messages) across restarts; `Bagong usapan` clears it after an Oo / Hindi.
- `lai-wrong` lets the senior mark a saved answer with `Mali`.

## How to get to it (user POV)

- Tap the centre `Lai` tab (raised yellow button), then `Mag-type` and type. **Web-reachable.**
- On the Lai tab, tap `Pindutin para magsalita` and speak. **Not verified on web** (no speech-to-text).
- On Home, tap `Magsalita. Kausapin si Lai`. This is the voice entry, so it is **not verified on web**.

## Driving it with Playwright MCP (web) and adb (Android)

Preconditions:

- Baseline state (Setup done, no memories, empty chat).
- The Lai header reads `Walang online AI · Filipino` (offline rules; replies below are exact).

- **Open Lai.** `await page.getByRole('button', { name: 'Lai', exact: true }).click()` (a pointer click; a DOM click does nothing on tabs). The tree shows `Bagong usapan`, `Pindutin para magsalita` and `Mag-type`.
- **Type the save.** `await page.getByRole('button', { name: 'Mag-type', exact: true }).click()`, then `await page.getByRole('textbox', { name: 'Mag-type dito' }).fill('Tandaan mo, nasa ibabaw ng ref ang salamin ko.')`, then click `Ipadala`. Within about 3 s the chat shows `Narinig ko po: Tandaan mo, nasa ibabaw ng ref ang salamin ko.` and `Itatala ko po: salamin, nasa ibabaw ng ref. Tama po ba?` with buttons `Oo` and `Hindi`.
- **Confirm.** Tap `Oo` with the `tap()` helper. A group named `Naitala ko po: salamin, nasa ibabaw ng ref. Offline na sagot` appears with `Lokasyon ng gamit. Na-save sa phone · <time>` and buttons `Ulitin`, `Mas mabagal`, `Mali`. The console logs `Lai turn: onlineAi=true intent=save_item_location path=rules failure=notConfigured`.
- **Restart (persistence and the busy reset).** Run `browser_run_code_unsafe` with `filename: .claude/skills/verify-alalay/scripts/reopen.js`, then tap the `Lai` tab again. The whole exchange, including the `Naitala ko po` group, is still there.
- **Recall.** Tap `Mag-type`, fill `Nasaan ang salamin ko?`, tap `Ipadala`. A group appears named `Kaninang <time> po, itinala ninyo. Ang salamin po ay nasa ibabaw ng ref. Offline na sagot`.
- **Second view.** Tap the `Library` tab. Under heading `Ngayon` there is a button `Salamin. ibabaw ng ref · <time>. Gamit. Baguhin`.
- **Proof.** Save the ARIA tree and a screenshot after `Oo` (`lai-save.typed.after-oo`), after `reopen.js` (`lai-save.typed.after-reload`), after the recall (`lai-recall.typed`) and on the Library tab (`lai-save.library-row`), plus `console.log`.
- **Cancel (not yet run).** Same save sentence, then `Hindi`. Expect no `Naitala ko po` group and no new Library row.
- **Android (proven 2026-12-05, Galaxy A12).** With `$ui = '.\.claude\skills\verify-alalay\scripts\adb_ui.ps1'`:
  - Open: `& $ui -Serial $s -Tap 'Lai'`, then `-WaitFor 'Mag-type'`, then `-Tap 'Mag-type'`.
  - Save: `-Field 0 -Text 'Tandaan mo, nasa ibabaw ng ref ang salamin ko.'`, then `-Tap 'Ipadala'`, then `-WaitFor 'Oo' -Timeout 20`. The list shows `Itatala ko po: salamin, nasa ibabaw ng ref. Tama po ba?`.
  - Confirm: `-Tap 'Oo'`. The list shows `Naitala ko po: salamin, nasa ibabaw ng ref.` and `Lokasyon ng gamit. Na-save sa phone · <time>`, and `field:0` is empty and enabled, so the next turn needs no restart.
  - Recall: `-Field 0 -Text 'Nasaan ang salamin ko?'`, then `-Tap 'Ipadala'`. The list shows `Kaninang <time> po, itinala ninyo. Ang salamin po ay nasa ibabaw ng ref.`
  - Restart: `adb -s $s shell am force-stop com.alalayai.alalay`, `am start -n com.alalayai.alalay/.MainActivity`, `-WaitFor 'Profile' -Timeout 30`, `-Tap 'Library'`. The row `Salamin. ibabaw ng ref · <time>. Gamit. Baguhin` is under `Ngayon`, and the Lai tab still shows the recall answer.
  - Proof: `-Shot` after each step, plus `logcat.txt` with both `Lai turn` lines (`intent=save_item_location`, `intent=recall`, `path=rules`).

## Gotchas

- **Web only, probable app bug:** after each reply, the ARIA tree shows `Mag-type dito` and `Ipadala` as `[disabled]`, and the textbox still holds the last text. The canvas draws an empty box, so the screenshot looks ready even though it isn't. A `fill()` then times out with `element is not enabled`. Lai waits for speech to finish (`awaitSpeakCompletion(true)` in `FlutterTtsService`), and the browser's `speechSynthesis` reports `TTS error: interrupted` and never completes, so the controller stays `busy`. Use `reopen.js` between turns. On the Galaxy A12 the box was empty and enabled after every reply, so this is web-only. Do not report it as a phone bug.
- The `Oo` and `Hindi` buttons sit inside the chat. If a pointer click is blocked, the DOM-click fallback works.
- A saved answer bubble repeats `Ulitin` and `Mas mabagal`. Use `.last()` for the newest one.
- Times in replies use the real clock (`12:13 PM`, `12:13 ng tanghali`). Match them with a regex, not exact text.
- With a Gemini key compiled in, the wording changes and `path=gemini`. Doctor warns about this. Rebuild without the key for this recipe.
- Sentences with doses ("2 tableta") are blanked or refused by design. Do not use them as save fixtures.
