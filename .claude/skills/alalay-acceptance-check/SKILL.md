---
name: alalay-acceptance-check
description: End-of-phase acceptance check for the Alalay capstone app. It verifies the phase's PRD requirement IDs (CC/SU/HO/BA/CH/MA/PA/SA/SE/RE/NF) against real evidence (flutter analyze, flutter test, cited code and tests), marks each one Met, Partial, Not met or Needs phone check, and writes the stop-and-summarize handoff the user requires before saying "continue". Use this whenever a phase or sprint of Alalay is finished or nearly finished, when the user asks "is phase N done?", "check this against the PRD", "which requirements are met?", "what's left for sprint 3?", or wants a status report for the panel or adviser, and before telling the user any Alalay phase is complete.
---

# Alalay acceptance check

The Alalay PRD gives every requirement an ID and a testable acceptance criterion. The
user's panel checks each phase against those IDs, so the end-of-phase report must cite
them. The user then verifies the work on a physical phone before saying "continue". An
honest report matters more than a flattering one. A requirement marked Met that fails on
the phone costs the user a trip back. A gap stated plainly costs nothing.

The full requirement table, sprint plan and non-goals are in
`references/prd-requirements.md`. Read the sections for the current phase before judging
anything, because the exact wording of each acceptance criterion is what gets tested.

## Steps

### 1. Identify the phase

The phases are the PRD sprints:
1 Setup and skeleton · 2 Basahin offline and Mga Alaala · 3 Chatbot and AI · 4 Paalala and
Sanayin · 5 offline, accessibility and integration · 6 pilot.
If the user doesn't say which phase, infer it from the work just done and say which one you
assumed.

### 2. Collect automatic evidence

Run these from the project root. The project's shell is PowerShell on Windows, and each
command works there as written.

```
flutter analyze
flutter test
python .claude/skills/alalay-acceptance-check/scripts/trace_ids.py --phase <N>
python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py
```

- `flutter analyze` must report **No issues found** (NF-14). Treat any info or warning as a
  failure. Fix it, or list it as a gap.
- `flutter test` includes `test/architecture/mvc_imports_test.dart`, so a pass also shows the
  MVC import rules hold.
- `trace_ids.py` lists where each ID is cited in `lib/` and `test/`. Treat a citation as a
  pointer only. **Open the cited code or test and confirm it does what the criterion says.**
  A comment tag on unfinished code is not evidence.
- `check_replies.py` covers CC-02 ("po", at most three sentences) and the no-dose rule.

If a command fails to run (for example, Flutter is not on PATH), say so in the report rather
than skipping the row silently.

### 3. Judge each requirement

Go through the phase's IDs plus the every-phase IDs (CC-01, CC-02, CC-06, NF-09, NF-10, NF-11,
NF-13, NF-14). Give each one exactly one status:

| Status | Use when |
|---|---|
| **Met** | A passing automated test exercises the acceptance criterion, or the criterion is structural and you verified it in code or config |
| **Needs phone check** | The code is in place, but only a real device can prove the criterion: exact alarms with the app closed, airplane-mode OCR, the installed TTS voice, timing targets, OEM battery behaviour |
| **Partial** | Some of the criterion works. Say which part is missing |
| **Not met** | Missing, or broken (a failing test counts here) |
| **Deferred** | The PRD schedules it in a later sprint, or it waits for the needs assessment (BA-11, CH-13) |

Read the criterion literally. CH-11 says "within 1 second, online or offline" and "never dials
by itself", so a test that only checks that the sheet appears is **Partial** until timing and
the no-auto-dial path are covered. CC-05 says "100% of guarded test phrases", so one failing
phrase makes it **Not met**.

Some requirements are satisfied by config rather than tagged code. Look for their evidence here:

| ID | Where the evidence usually is |
|---|---|
| CC-06 / NF-09 | `AndroidManifest.xml` (`allowBackup=false`, `dataExtractionRules`), `AppDatabase.openEncrypted` + `flutter_secure_storage` key, no recorder package in `pubspec.yaml`, temp image deleted in the Basahin controller |
| NF-10 | The prompt builders in `services/ai/`: only the transcript + 3 turns, OCR text, or retrieved records |
| NF-11 | `_db.transaction` around multi-row writes in `lib/repositories/` |
| NF-13 | `strings_fil.dart` / `reply_templates.dart`, `AppLanguage` default in `AppSettings` |
| NF-14 | `flutter analyze` result + architecture test + unit tests for every parser and scheduler |
| NF-05 / NF-06 | `lib/config/theme.dart` colours and button minimum height (64 dp) |
| NF-07 | A widget test at the largest calibrated text size on a 360×740 surface |

Also scan for **non-goal drift** (PRD §12): a dose field, a login screen, Firestore or Auth
imports, cloud sync, handwriting OCR, or AI-generated practice questions. Report anything found
as Not met under the related ID.

### 4. Write the report

Use this structure. Keep the table compact, one row per ID, with evidence as `file:line` or a
test name.

```markdown
## Phase <N> acceptance check: <phase name>

**Automatic checks:** flutter analyze: <No issues / N issues> · flutter test: <N passed, M failed> · replies check: <OK / N problems>

| ID | Pri | Requirement | Status | Evidence / gap |
|---|---|---|---|---|
| SU-06 | Must | Consent | Met | `setup_controller_test.dart` "cannot finish without consent"; consent_date + version saved in `finish()` |
| SU-08 | Should | Voice and speech pack check | Needs phone check | Logic tested with fakes; real Filipino voice detection varies by phone |
| ... |

**Must requirements:** <x> Met · <y> Needs phone check · <z> Partial/Not met

### Gaps to fix before this phase is done
- <ID>: <what is missing, and the smallest change that closes it>

### Phase summary
**Built:** <2–5 bullets in plain language>
**Tested:** <what the automated tests cover, with the counts>
**You need to do on the phone:** <numbered steps; see below>
```

### 5. Manual steps for the user

The user works on Windows with VS Code, the Android command-line tools and a USB-connected
phone. **There is no Android Studio**, so give terminal commands, never Android Studio menus.
Make each step concrete enough to follow without asking, and say what they should see:

- Build and install: `flutter run --release` (test release builds; debug is slower and
  behaves differently for alarms).
- Airplane mode (CC-07 and BA-03): ask them to switch it on from the quick settings. On
  Android 11+ they can also use `adb shell cmd connectivity airplane-mode enable`, and
  `... disable` to switch it back.
- Alarms with the app closed (PA-01): swipe the app away, lock the phone, wait for the time.
  `adb shell dumpsys alarm | Select-String alalay` shows the scheduled alarms.
- Reboot survival (PA-08): `adb reboot`, then wait for the next reminder.
- Each "Needs phone check" row becomes one numbered step, with the requirement ID in brackets.

### 6. Stop

End the turn after the report. **Do not start the next phase** until the user says "continue"
or clearly asks to proceed. This is the user's standing rule, because they verify each phase
on a real phone first. If gaps remain, offer to fix them inside the current phase.
