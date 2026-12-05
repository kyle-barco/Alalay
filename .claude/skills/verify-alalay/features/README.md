# Alalay verification map

This folder is the maintained source for verifying Alalay's user-facing behaviour. Read this index before driving, then use the matching feature file as the recipe. Launch, Doctor, Evidence and Cleanup are in [../SKILL.md](../SKILL.md).

## Baseline preconditions

- Web lane: a release build that Doctor reports fresh (`dart .claude/skills/verify-alalay/scripts/doctor.dart <port> <pid>` prints all `OK`), served by this run's own `serve_web.dart 0` on a new port.
- Built without a Gemini key, so Lai answers with offline rules (`Walang online AI · Filipino` under the Lai title).
- `complete_setup.js` has run on the new origin. Seed state: Filipino, `Ako lang po`, default text size and voice, `Wala akong gamot`, default practice time (9:00 AM), own name `Rosa`, no family number, no Library lock, no memories, no reminders.
- Viewport 390×844.
- Android lane: the debug APK from SKILL.md installed on a phone that either had no Alalay before, or whose Alalay data the user said is disposable. Same seed as web.
- Never drive a server or device that this run did not start.

## Driving conventions

- Start each recipe from the baseline state unless its preconditions say otherwise.
- Use ARIA roles and exact accessible names: `page.getByRole('button', { name: 'Oo', exact: true }).last()`. Names are the Filipino UI strings from `lib/utils/strings_fil.dart`.
- Tap with the `tap()` helper from SKILL.md: pointer click first, DOM `el.click()` as a fallback.
- Run browser steps in `browser_run_code_unsafe` (Playwright MCP). Run Android steps through `scripts/adb_ui.ps1` in PowerShell.
- After every reload, re-enable semantics. `reopen.js` does this.
- Restore the seed by starting a new server on port `0` (new origin), not by deleting rows.

## Proof and skip reporting

- Capture the user action and the resulting state, not only the final screen.
- UI proof is an ARIA snapshot plus a screenshot, both under `build/verify-alalay/<run-id>/`.
- A save is proven from a second user-facing view (another tab, or after `reopen.js`).
- Name every artifact with the feature ID and entry point, such as `lai-save.typed.after-oo.aria.yml`.
- Report an unreachable entry point with the attempted step and the missing capability (mic, camera, alarms, dialer, biometrics on web).
- Do not report a skipped entry point as verified through a different path.

## Feature entry contract

Each feature file starts with an H1 title and one paragraph describing the user-visible behaviour. It then uses exactly four H2 sections in this order:

1. `Sub-features` lists short IDs, one line for each behaviour.
2. `How to get to it (user POV)` lists every user entry point, including the ones the web lane cannot reach.
3. `Driving it with Playwright MCP (web) and adb (Android)` starts with `Preconditions:` and uses labelled bullets that pair each user action with an exact command and the observable result.
4. `Gotchas` lists traps that can waste or invalidate a run.

Keep implementation details out of the map. Name only user paths, stable handles, required state, commands and observable proof.

## Features

- [First-launch Setup](./setup.md): the eight-step onboarding, from language choice to Home. **Proven on web and Android** 2026-12-05 (web: `complete_setup.js`; Android: SKILL.md Launch step 5). Permission grants not yet run.
- [Lai: save and recall](./lai-save-recall.md): tell Lai where something is, confirm the repeat-back, ask for it later. **Proven on web and Android** 2026-12-05, including persistence across a force-stop on the phone.
- [Library](./library.md): browse, filter, search and edit saved memories; optional lock.
- [Paalala reminders](./paalala.md): reminder list, medicine and date tabs, history; reminders added through Lai.
- [Profile and Settings](./profile-settings.md): name, text size, voice, theme, Library lock, terms, full settings.
