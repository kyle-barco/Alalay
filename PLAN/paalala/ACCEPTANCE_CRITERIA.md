# Paalala: acceptance criteria

| | |
|---|---|
| **Status** | Draft (awaiting user approval) |
| **Last updated** | 2026-11-25 |

## PRD requirements

| ID | Pri | Acceptance criterion (verbatim from PRD) | Evidence | Status |
|---|---|---|---|---|
| PA-01 | Must | The reminder fires within 1 minute of its time with the phone idle and the app closed, on phones where exact alarms are allowed | Needs phone check (`flutter-android-reminders` → device-testing) | ☐ |
| PA-02 | Must | Full-screen alert with spoken question, caption, screen flash and a vibration pattern per type (medicine and appointment differ) | `paalala_controller_test.dart` (say + pattern per type); `paalala_screen_test.dart` (caption, flash); phone check for full-screen | ☐ |
| PA-03 | Must | If full-screen alerts are not allowed, a high-priority notification with sound and vibration opens the Paalala screen | Phone check (revoke full-screen, tap notification, warm + cold start) | ☐ |
| PA-04 | Must | "Oo", "Hindi pa" and "Mamaya na" work by tap or voice; each answer is logged with its time | Controller test per answer × tap/voice; repository test on `reminder_responses` | ☐ |
| PA-05 | Must | "Mamaya na" or no answer repeats after 10 minutes, up to three times, then the reminder is logged as missed | `reminder_test.dart` snooze/missed; controller test (reschedule +10 from answer; reconcile → missed + `none`) | ☐ |
| PA-06 | Must | "Oo" to a medicine reminder writes a medicine log, so "Nakainom na ba ako?" answers correctly | Controller test: Oo → `medicine_log` memory exists; repository transaction test | ☐ |
| PA-07 | Should | Date reminders fire the evening before and the morning of the date; the senior can change this | `basahin_controller_test.dart` (two rows); settings test (times saved) | ☐ |
| PA-08 | Must | Pending reminders are rescheduled after a restart or a clock or time-zone change | Controller `sync()` test with fake tz change; phone check `adb reboot` | ☐ |
| PA-09 | Must | Reminder text never states or changes a dose | Existing `Reminder.validate()` test + notification title/body test; `check_replies.py` | ☐ |
| NF-04 | — | Delay between scheduled time and alert within 1 minute where exact alarms are allowed | Phone check | ☐ |
| HO-02 | Must | Home shows the next reminder and whether today's practice is done | Existing `home_screen_test.dart` still passes after answers change status | ☐ |

## User flows
1. **Medicine, answered Oo.** At 08:00 the phone (locked, app closed) shows the full-screen Paalala. It speaks "Nakainom na po ba kayo ng <name>?", shows the caption, flashes, and vibrates `medicine`. Senior taps or says "Oo". The response is logged, the reminder is `confirmed`, a `medicine_log` memory is saved, the remaining repeats are cancelled, and the next occurrence stays scheduled. Spoken confirmation, then the screen closes.
2. **Mamaya na → repeat.** Answer logged as `mamaya_na`. The alert comes again 10 min after the answer, up to 3 repeats.
3. **No answer → missed.** All 3 pre-scheduled repeats fire unanswered. On next app open, the reminder is `missed` with a `none` response.
4. **Bill date from Basahin.** Senior accepts the date offer, so two reminders exist: the evening before at the configured time and the morning of. Both fire with the `appointment` pattern.
5. **Fallback.** Full-screen revoked. A heads-up notification with sound and vibration appears; tapping it opens the Paalala screen for that reminder (app running *and* cold start).

## Edge cases
- [ ] Reminder time already past when scheduling → never scheduled (existing `insert` guard)
- [ ] App killed between answer and DB write → no half-state (single transaction)
- [ ] Two reminders due at the same minute → both alert, one after the other
- [ ] Notification tapped for a reminder that's no longer pending → screen says so and closes; no crash
- [ ] Medicine schedule ended (`end_date`) → remaining occurrences `expired`, alarms cancelled
- [ ] Next occurrence across midnight and month end computes correctly
- [ ] Time-zone change while app closed: reconciled on next open (no native receiver; listed as a limitation)
- [ ] Pending alarm count stays well under Android's ~500 cap with a 7-day window

## Error handling
- [ ] Exact alarms denied → inexact schedule + spoken/captioned explanation + a way to open the setting
- [ ] Notifications permission denied → Paalala screen shows how to fix it (SU-07 wording)
- [ ] Speech recognizer unavailable → tap answers still work
- [ ] Plugin throws on schedule → logged with `AppLogger`, reminder stays pending and is retried on next sync

## UI / accessibility
- [ ] Every spoken output has a caption and a vibration pattern (CC-01)
- [ ] Replies use "po", at most 3 sentences; "Mas mabagal" replays slower (CC-02)
- [ ] Text from `ReplyTemplates` / `StringsFil` only
- [ ] Oo / Hindi pa / Mamaya na buttons ≥ `AlalayTheme.minButtonHeight` (NF-06); colors `confirm` / `danger` from `AlalayTheme`
- [ ] No overflow at text scale 2.2× on 360×740 (NF-07)
- [ ] `Semantics` on all three answer buttons
- [ ] Paalala screen is reachable while the Library lock is on (never locked)

## Tests required
- [ ] `test/models/reminder_test.dart`: notification ID math, evening/morning date-reminder times
- [ ] `test/repositories/repositories_test.dart`: answer transaction writes response + status (+ next occurrence)
- [ ] `test/services/database/schema_migration_test.dart`: v2 → v3 keeps settings data
- [ ] `test/controllers/paalala_controller_test.dart`: answers, repeats, reconcile, sync after tz change, using a `FakeNotifications`
- [ ] `test/views/paalala_screen_test.dart`: caption, buttons, 2.2× text

## Definition of Done
- [ ] All Must rows ☑ or 📱
- [ ] `dart format lib/ test/` · `flutter analyze` (No issues found) · `flutter test` all pass
- [ ] `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py` passes
- [ ] IMPLEMENTATION_PLAN.md phases all Completed; AI_HANDOFF.md updated
- [ ] `alalay-acceptance-check` run for phase 4 (Paalala rows); report shown to user
- [ ] User confirmed PA-01, PA-03, PA-08, NF-04 on a real phone (release build)
- [ ] PLAN/README.md index row → **Done**
