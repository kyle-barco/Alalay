# Device testing reminders (Windows, PowerShell, no Android Studio)

Give the user these steps as numbered instructions, tagged with requirement IDs. Each one
says what they should see. Test **release** builds, because debug builds are slower and some
OEMs treat them differently:

```powershell
flutter run --release
```

## Inspect what is scheduled

```powershell
adb shell dumpsys alarm | Select-String -Context 0,3 com.alalayai.alalay
```

Each pending reminder attempt appears as an `RTC_WAKEUP` alarm. If nothing is listed after
scheduling, check the manifest receivers and `canScheduleExactNotifications()`.

## PA-01: fires within 1 minute with the app closed and the phone idle

1. Create a reminder 3 minutes ahead.
2. Swipe Alalay away from Recents and lock the screen.
3. Optional, to force Doze: `adb shell dumpsys deviceidle force-idle`
4. Expected: the full-screen alert (or a heads-up, if full-screen is denied) appears within 1
   minute of the time, with sound and vibration.
5. Undo Doze: `adb shell dumpsys deviceidle unforce`

## PA-05: repeats every 10 minutes, then missed

Let the alert go unanswered. It should come back at +10, +20 and +30 minutes. Then open the app:
the reminder should show as missed, with a `none` response logged.

## PA-03: fallback when full-screen is denied

Android 14+: Settings → Apps → Alalay → "Full screen notifications" → off. Fire a reminder.
Expected: a heads-up notification with sound and vibration. Tapping it opens the Paalala
screen, including when the app was fully closed (the cold-start path).

## PA-08: reboot and time-zone change

- Reboot: schedule a reminder 5 minutes ahead, run `adb reboot`, unlock after boot, and do not
  open Alalay. Expected: it still fires.
- Time zone: Settings → System → Date & time → turn off automatic time zone → pick another
  zone (for example Tokyo, +1 h). Open Alalay. Expected: the reminders still fire at the same
  **local** wall-clock time. Check with `dumpsys alarm`. Switch back to automatic afterwards.

## Exact alarm revoked

Settings → Apps → Special app access → Alarms & reminders → Alalay → off. Open Alalay.
Expected: Setup or Settings explains in Filipino that reminders may be late and opens the
screen to fix it. Reminders are still scheduled, but as inexact.

## OEM battery savers (test on every respondent phone model)

| Brand | Where to look |
|---|---|
| Xiaomi / Redmi / POCO | Settings → Apps → Alalay → Autostart **on**; Battery saver → **No restrictions** |
| OPPO / realme | Settings → Battery → Alalay → Allow background activity; App auto-launch **on** |
| vivo | Settings → Battery → Background power consumption → Alalay → allow |
| Tecno / Infinix | Phone Master → App auto-start **on**; Battery → Alalay → not optimized |
| Samsung | Settings → Battery → Background usage limits → remove Alalay from Sleeping / Deep sleeping apps |

Menu names differ by OS version. https://dontkillmyapp.com has current per-brand steps. Record
each phone model and its result, because the PRD lists missed alarms on budget phones as a risk
to report.
