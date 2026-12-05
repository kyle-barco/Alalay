# Paalala reminders

Paalala shows today's reminders, medicine schedules and date reminders, plus a history of past ones. Reminders are added by asking Lai ("Paalalahanan mo ako ...") or during Setup (medicines). On a phone they fire as exact alarms with full-screen alerts, and tapping a notification opens Paalala on that reminder.

## Sub-features

- `paalala-today` lists today's reminders under `Ngayon`, or shows `Walang paalala ngayong araw.`.
- `paalala-medicines` (`Gamot`) and `paalala-dates` (`Mga petsa`) list those kinds.
- `paalala-history` (`Kasaysayan`) lists past reminders and responses.
- `paalala-add-lai` creates a reminder from a Lai sentence after a repeat-back.
- `paalala-fire` fires the alarm at the set time with the app closed (Android only).
- `paalala-tap` opens `/paalala` with the reminder id from a notification tap, including a cold start (Android only).

## How to get to it (user POV)

- `Mga Gamit` tab → `Paalala. Gamot, petsa, at home checks. ...`. The route is `#/paalala`.
- Say or type to Lai: "Lai, buksan ang Paalala." (the hint text on Mga Gamit).
- Home's `Susunod na paalala` card shows the next reminder.
- Tap a reminder notification. **Android only.**

## Driving it with Playwright MCP (web) and adb (Android)

Preconditions:

- Baseline state (no reminders).

- **Open.** Pointer-click the `Mga Gamit` tab, then `page.getByRole('button', { name: /^Paalala\./ }).first()`. The URL becomes `#/paalala`. The tree shows `Back`, `Paalala Mga paalala <weekday>, <date>`, buttons `Ngayon`, `Gamot`, `Mga petsa`, the text `Walang paalala ngayong araw.` and `Kasaysayan`. (Observed 2026-12-05.)
- **Add through Lai (not yet run).** On the Lai tab, type `Paalalahanan mo ako bukas ng alas tres` → expect a repeat-back with `Oo` / `Hindi` → `Oo` → `reopen.js` → Mga Gamit → Paalala → `Mga petsa` or tomorrow's list shows a 3:00 PM reminder. On web the console logs `Alarm not scheduled: web has no scheduled alarms.`, which is expected and is not a pass for `paalala-fire`.
- **Proof.** ARIA tree and screenshot of the list before and after the add, plus `console.log`.
- **Android fire (not yet run).** Add a reminder two minutes ahead, press Home (`adb shell input keyevent KEYCODE_HOME`), wait, then take `adb exec-out screencap -p` when it fires and check `adb shell dumpsys alarm | Select-String com.alalayai.alalay`. Then tap the notification and confirm Paalala opens on that reminder.

## Gotchas

- Web never schedules alarms, so `paalala-fire` and `paalala-tap` are **not verified on web**. Only the list UI and the Lai add path are.
- The date line uses the real date. Match it with a regex.
- On Android 14+, exact alarms and full-screen intents need the Setup step 7 permissions. If they are not granted, the alarm comes late or as a plain notification.
- Do not use dose wording ("dalawang tableta") in reminder fixtures. Doses are never stored.
