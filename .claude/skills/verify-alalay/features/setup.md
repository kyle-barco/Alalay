# First-launch Setup

On first launch the senior goes through a spoken, one-step-per-screen onboarding. They choose a language, answer whether they share the phone, pick a text size and voice, add or skip daily medicines, pick a practice time, optionally add a family number and their own name, see the permission requests, and accept a short consent with a comprehension check. The last screen greets them by name and opens Home.

## Sub-features

- `setup-language` chooses Filipino or English (unnumbered first screen).
- `setup-phone` records whether the phone is shared (step 1; a choice is required).
- `setup-reading` picks the text size: 1x, 1.4x or 2x (step 2).
- `setup-listening` sets voice loudness, speed and tone (step 3).
- `setup-medicines` adds daily medicines or skips them with `Wala akong gamot` (step 4).
- `setup-practice` picks Umaga, Hapon, Gabi or a custom time (step 5).
- `setup-family` takes a family mobile number, family name and own name, all optional (step 6).
- `setup-ready` runs the voice check and permission requests (step 7, two screens).
- `setup-consent` asks a quiz question and needs a checkbox before `Sumasang-ayon po ako` (step 8).
- `setup-done` shows `Handa na po, <name>!` and `Pumunta sa Home`.

## How to get to it (user POV)

- Open the app for the first time (no saved settings). Web: a new origin. Android: after install or `pm clear`.
- There is no way back into Setup from the app once it is finished.

## Driving it with Playwright MCP (web) and adb (Android)

Preconditions:

- A new server origin (`serve_web.dart 0`), and the page navigated to it.
- Doctor reports all `OK`.

- **Whole flow (scripted).** Run `browser_run_code_unsafe` with `filename: .claude/skills/verify-alalay/scripts/complete_setup.js`. It returns `log` with `2 reading` … `8 consent`, `done`, `home http://127.0.0.1:<port>/`, and a Home ARIA tree containing `Rosa` and the five tab buttons.
- **Fresh origin lands on Setup.** Before the script, the URL is `http://127.0.0.1:<port>/#/setup` once the app loads, and the tree has heading `Wika`, buttons `Filipino` and `English`, and `Magpatuloy` (the welcome screen's button; every later step says `Susunod`).
- **Required choice blocks.** On step 1, tapping `Susunod` before `Ako lang po` or `May kahati po` leaves `Hakbang 1 sa 8` on screen.
- **Name is saved.** On step 6, click `input[aria-label="Pangalan ninyo (opsyonal)"]`, wait until it has `autocorrect="on"` (Flutter has taken over the field), then `.fill('Rosa')` and continue. A `fill` before that lands in the DOM input only and Setup ends with `Handa na po!`. The done screen reads `Handa na po, Rosa!` and Home's greeting contains `Rosa`. After `reopen.js`, the app opens on Home (not `#/setup`) and the greeting still contains `Rosa`.
- **Consent gate.** On step 8, tap `Sa phone ko`, then the checkbox `Naintindihan ko at sumasang-ayon po ako.` (its `aria-checked` becomes `true`), then `Sumasang-ayon po ako`.
- **Proof.** `browser_snapshot` → `build/verify-alalay/<run-id>/setup.done.aria.yml`, `browser_take_screenshot` → `setup.done.png` on the done screen, and again on Home after `reopen.js`.
- **Android (proven 2026-12-05, Galaxy A12).** Same labels, driven with `adb_ui.ps1`. The full command sequence is in SKILL.md → Android lane → Launch step 5. Proof: `-Shot build/verify-alalay/<run-id>/setup.done` on `Handa na po, Rosa!`, then `setup.home` after `Pumunta sa Home`; the Home list contains `Magandang <time>, Rosa`. Step 7's permission rows (`Camera ...`, each with `Payagan`) open real system screens; return with `adb -s <s> shell input keyevent KEYCODE_BACK` and check the row's `Hindi pa pinayagan` status changed. This is not yet run.

## Gotchas

- The Setup bottom button (`Susunod`, `Malinaw na po`, `Sumasang-ayon po ako`) fails a pointer click with `intercepts pointer events`. Use the DOM-click fallback.
- Step 3's forward button is `Malinaw na po`, not `Susunod`. Step 8's is `Sumasang-ayon po ako`.
- `Katamtaman` appears twice on step 3 (speed and tone). Scope it, or use `.nth()`.
- Step 7 is two screens with the same `Hakbang 7 sa 8` label. The second shows six `Payagan` buttons. On web each permission check logs `UnimplementedError ... on web` and nothing is granted, so permissions are **not verified** on web.
- A reused port opens straight on Home, because the persistent Playwright profile kept that origin's database. `complete_setup.js` throws `Not a fresh origin`.
- `Wala akong gamot` speaks and then moves to step 5 by itself, but only once speech finishes. On a phone it advances, so an extra `Susunod` goes straight past the practice step (keeping its default time). On web speech never finishes, so the script taps `Susunod`. Wait for `Hakbang 5 sa 8` before tapping again.
- Android: the screen is short (720×1600 on the A12), so `Wala akong gamot`, the name fields and the consent checkbox start below the fold. `adb_ui.ps1 -Tap` scrolls to find them. The three step 6 fields have no label in the dump: own name is `-Field 2` before any scrolling. List the screen first if the layout changes.
- The greeting changes with the time of day (`Magandang umaga/hapon/gabi`). Assert on the name, not the greeting.
- The medicine-add path (`Oo, umiinom po ako`) has not been driven yet. It is a repeat-back form. Record what it needs here when it is first run.
