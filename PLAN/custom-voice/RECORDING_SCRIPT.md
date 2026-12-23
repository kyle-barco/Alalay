# Custom voice: recording script

| | |
|---|---|
| **For** | The team member whose voice AlalAi will use |
| **Status** | Draft. Sessions 1 to 8 and 10 can start once the PRD is Approved and the voice consent is signed. Consent lines (S9-03 to S9-11) wait for the adviser's final text |
| **Size** | 452 lines, about 32 minutes of finished audio (422 lines are played in the app) |
| **Last updated** | 2026-12-23 |

## How to use this script

- Read the words in **Read this** exactly. Text in *[brackets]* tells you how to say a number or word; do not read the brackets.
- Tick the box when two good takes are saved (three for session 8).
- Save masters as `<file name>_take1.wav`. The `.m4a` name in the table is what the app will use; it is made later.
- If a sentence feels wrong to say aloud, stop and tell the team. Do not change the words yourself: the app shows the same words on screen.
- All files are shared by Android and iOS, except the rows marked *Android only*. The three notification sounds (S9-01, S9-02 and S5-18) are also converted to `.caf` for iPhone.
- **Pri**: C = Critical, H = High, M = Medium, L = Low. If time is short, record C and H first.

**Your voice in every session:** a kind grandchild talking to a lolo or lola. Warm, clear, unhurried, about 110 words a minute. Short pause at commas, full stop at periods. Smile lightly, never sound like an advertisement and never like talking to a child. Say "po" softly.

**Pronunciation:** AlalAi = "alalay". Lai = "lay". PIN = "pin". OTP = "o-ti-pi". 911 = "nayn-wan-wan". Settings, Home, Library, Gallery, camera, fingerprint, scam: ordinary Taglish.

## Before you record

| | |
|---|---|
| **Room** | Small, with a bed, curtains or clothes. Electric fan, aircon and ref off; phone on airplane mode. Listen for roosters, tricycles and rain |
| **Microphone** | Same microphone and same room every session. A USB condenser with a pop filter is best. Without one, use one good phone in the voice recorder's lossless (WAV) mode |
| **Position** | 15–20 cm from the mouth, slightly to one side so "p" and "b" do not pop. Mark the spot with tape |
| **Level** | Normal speech peaks between -12 and -6 dB, never touching 0. No automatic gain or noise suppression |
| **Format** | WAV, mono, 48 kHz, 24-bit |
| **Each line** | Half a second of silence, the line, half a second of silence. Two good takes; three for session 8 |
| **Each session** | 45 minutes at most, water nearby, no recording with a cold. Before starting, play S1-07 from session 1 and match it. Record 10 seconds of silent room every time |
| **Misread** | Stop, breathe, read the whole line again. Never patch one word |

**Order:** 1 to 6 and 8 first, then 7, then 10. Session 9's consent comes last. Record S1-07, S3-10, S5-02 and S8-06 as a test first, and have two seniors listen before recording everything.

**After recording (someone else can do this):** choose the take, trim to 100 ms at each end, light noise reduction only if hiss is audible, then match loudness to **-18 LUFS, peaks under -2 dB**. Export AAC `.m4a`, mono, 48 kHz, 64 kbps. With `ffmpeg` (not installed on the project PC yet), one script can do trimming, loudness and export for every file.

**Masters:** `voice-masters/<session>/<ID>_take1.wav`, outside the Git repository, in one encrypted drive plus one backup.

**Consent of the voice owner.** Signed before session 1, using the form at the end of this file. It covers: the recordings, the voice model, use inside AlalAi and the thesis only, no other use, who holds the masters, and his right to withdraw (then clips and model are deleted and the next build uses the phone voice). His voice is personal data under the Data Privacy Act. Clips inside an installed app can always be extracted, so he should know that before signing.

---

## Session 1. Introduction and Setup

*Style: welcoming and patient. Instructions slightly slower. Errors gentle, never blaming.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S1-01 | Magandang araw po! Ako po si Lai, ang katulong ninyo sa AlalAi. Pumili po muna tayo ng wika. | `introduction/setup_welcome.m4a` | Setup opens | C |
| ☐ | S1-02 | Kailangan ko po ng ilang pahintulot para gumana nang maayos. Pindutin po ang bawat kahon. | `introduction/setup_permissions.m4a` | Step 1 opens | C |
| ☐ | S1-03 | Pakicheck po muna ang mga kailangan bago tayo tumuloy. | `introduction/setup_permissions_required.m4a` | Next pressed too early | H |
| ☐ | S1-04 | Tingnan po ang mga linya. Pindutin po ang pinakamaliit na linyang nababasa ninyo nang malinaw. | `introduction/setup_reading.m4a` | Step 2 opens | C |
| ☐ | S1-05 | Salamat po. Ganito na po kalaki ang mga titik. | `introduction/setup_reading_chosen.m4a` | A text size is chosen | M |
| ☐ | S1-06 | Pakinggan po ako. Ayusin po ang lakas at bilis hanggang malinaw sa inyo. | `introduction/setup_listening.m4a` | Step 3 opens (new text) | C |
| ☐ | S1-07 | Magandang araw po. Ganito po ang boses ko. Malinaw po ba? | `introduction/listening_sample.m4a` | Voice sample, speed or volume changed (Setup, Settings) | C |
| ☐ | S1-08 | Susuriin ko po kung may Filipinong boses at pananalita ang telepono. Maaari rin pong i-download si Lai para gumana kahit walang internet. | `introduction/setup_downloads.m4a` | Step 4 opens | H |
| ☐ | S1-09 | Sabihin po ngayon: Magandang umaga. | `introduction/speech_test_prompt.m4a` | Mic test starts | H |
| ☐ | S1-10 | Hindi ko po kayo narinig. Pakiulit po. | `introduction/speech_not_heard.m4a` | Mic test heard nothing | H |
| ☐ | S1-11 | Wala pong offline na Filipino na pananalita sa teleponong ito. Kapag walang internet, gamitin po ang malalaking pindutan. | `introduction/speech_pack_missing.m4a` | Offline speech pack missing | H |
| ☐ | S1-12 | Andyan pa po ba kayo? | `introduction/still_there.m4a` | Mic test timed out | H |
| ☐ | S1-13 | Are you still there? | `introduction/still_there_en.m4a` | Same, English chosen | L |
| ☐ | S1-14 | Bago po tayo magsimula, pakinggan o basahin po ang kasunduan. Pindutin po ang Sumasang-ayon kung payag kayo. | `introduction/setup_consent.m4a` | Step 5 opens | C |
| ☐ | S1-15 | Kailangan po muna ang inyong pahintulot bago magpatuloy. | `introduction/setup_consent_required.m4a` | Next without agreeing | H |
| ☐ | S1-16 | Tapos na po ang pagsisimula. Pindutin po ang Pumunta sa Home para magamit ang AlalAi. | `introduction/setup_done.m4a` | Setup finished | C |
| ☐ | S1-17 | May iniinom po ba kayong gamot araw-araw? Ilagay po ang pangalan o para saan, ang oras, at ilang araw. Kung wala, pindutin po ang Wala akong gamot. | `introduction/setup_medicines.m4a` | Medicines task opens | C |
| ☐ | S1-18 | Kung gusto po ninyo, ilagay ang numero ng isang kapamilya. Ito po ang tatawagan ng pindutang Tawagan ang pamilya. | `introduction/setup_family.m4a` | Family task opens | H |
| ☐ | S1-19 | Pumili po ng oras ng pagsasanay araw-araw. Dalawa o tatlong maikling tanong lang po ito. | `introduction/setup_practice.m4a` | Practice task opens | H |
| ☐ | S1-20 | Kayo lang po ba ang gumagamit ng teleponong ito, o may kasama kayo? | `introduction/setup_phone.m4a` | Phone lock task opens | H |
| ☐ | S1-21 | Lalagyan ko po ng kandado ang Library at Pamilya. Pumili po ng apat na numero bilang PIN, at ilagay ito nang dalawang beses. | `introduction/setup_lock.m4a` | "May kahati po" chosen | H |
| ☐ | S1-22 | Salamat po. Naitala ko na po ito. | `introduction/setup_task_done.m4a` | Any setup task finished | M |
| ☐ | S1-23 | Sige po, walang gamot na itatala. Maaari po itong idagdag mamaya. | `introduction/no_medicines.m4a` | "Wala akong gamot" | M |
| ☐ | S1-24 | Pangalan lang po ng gamot ang ilalagay, walang dose. Pakiulit po. | `introduction/medicine_dose_rejected.m4a` | A dose was typed | H |
| ☐ | S1-25 | Kailangan po ng kahit isang oras ng pag-inom. | `introduction/medicine_needs_time.m4a` | No time chosen | H |
| ☐ | S1-26 | Ilang araw po? Maglagay po ng numero, o piliin ang Walang katapusan. | `introduction/medicine_bad_days.m4a` | Bad number of days | M |
| ☐ | S1-27 | Mukhang mali po ang numero. Pakisuri po ulit. | `introduction/invalid_phone.m4a` | Wrong phone number (Setup task, Settings) | H |
| ☐ | S1-28 | Naitala ko na po ang PIN. | `introduction/pin_saved.m4a` | PIN saved | M |
| ☐ | S1-29 | Hindi po magkapareho ang dalawang PIN. Pakiulit po. | `introduction/pin_mismatch.m4a` | PINs differ | H |
| ☐ | S1-30 | Apat na numero po ang PIN. Pakiulit po. | `introduction/pin_invalid.m4a` | PIN not 4 digits | H |
| ☐ | S1-31 | Walang fingerprint na naka-set sa teleponong ito. PIN na lang po ang gagamitin natin. | `introduction/fingerprint_missing.m4a` | Fingerprint not available | M |

## Session 2. Permissions

*Style: calm and reassuring. He is explaining why, not demanding.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S2-01 | Kailangan ko po ang mikropono para marinig kayo. Hindi ko po itinatabi ang inyong boses. | `permissions/permission_microphone.m4a` | Microphone box tapped | C |
| ☐ | S2-02 | Kailangan ko po ang camera para mabasa ang papel, gamot at text. | `permissions/permission_camera.m4a` | Camera box tapped | H |
| ☐ | S2-03 | Kailangan ko po ito para maipaalala ang gamot at mga petsa. | `permissions/permission_notifications.m4a` | Notifications box tapped | C |
| ☐ | S2-04 | Kailangan ko po ito para tumunog ang paalala sa eksaktong oras. Bubuksan ko po ang Settings, pakibuksan po ang switch para sa AlalAi. | `permissions/permission_exact_alarms.m4a` | Exact alarm box tapped. *Android only* | C |
| ☐ | S2-05 | Kailangan ko po ito para lumabas ang paalala sa buong screen. Bubuksan ko po ang Settings, pakibuksan po ang switch para sa AlalAi. | `permissions/permission_full_screen.m4a` | Full screen box tapped. *Android only* | H |
| ☐ | S2-06 | Kailangan ko po ito para hindi patayin ng telepono ang mga paalala. Pindutin po ang Payagan sa susunod na tanong. | `permissions/permission_battery.m4a` | Battery box tapped. *Android only* | H |
| ☐ | S2-07 | Hindi pa po ito pinayagan. Buksan po ang Settings ng telepono at payagan ang AlalAi. | `permissions/permission_denied.m4a` | Permission refused (Setup, Lai, Basahin, Library, Pakinggan) | C |
| ☐ | S2-08 | Hindi na po lumalabas ang tanong para dito. Bubuksan ko po ang Settings; pindutin po ang Permissions at payagan ang AlalAi. | `permissions/permission_blocked.m4a` | Phone no longer asks | H |
| ☐ | S2-09 | Hindi po eksakto ang oras ng mga paalala dahil hindi pa pinayagan ang eksaktong alarma. Buksan po ang Settings at payagan ang AlalAi. | `permissions/exact_alarm_denied.m4a` | Exact alarms are off. *Android only* | H |

## Session 3. Lai's replies

*Style: friendly conversation. S3-09 and S3-10: serious, steady and slower, never alarmed. S3-26: firm and careful.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S3-01 | Mabuti po, salamat. Ano po ang maitutulong ko? | `assistant/local_greeting.m4a` | "Kumusta", "Hello" | H |
| ☐ | S3-02 | Walang anuman po. | `assistant/local_thanks.m4a` | "Salamat" | M |
| ☐ | S3-03 | Kaya ko pong tandaan kung saan ninyo inilagay ang mga gamit, at ipaalala ang gamot at lakad. Itanong lang po, gaya ng "Nasaan ang salamin ko?" | `assistant/local_help.m4a` | "Ano ang kaya mong gawin?" | H |
| ☐ | S3-04 | Wala na po kayong paalala ngayong araw. | `assistant/no_reminders_today.m4a` | Asked for today's reminders, none left | H |
| ☐ | S3-05 | Wala pa po kayong susunod na paalala. | `assistant/no_next_reminder.m4a` | Asked for the next reminder, none | M |
| ☐ | S3-06 | Pakiulit po? | `assistant/pakiulit.m4a` | Not heard or not understood (Lai, Basahin, Library, Sanayin) | C |
| ☐ | S3-07 | Wala pa po akong naitalang tungkol diyan. | `assistant/not_found.m4a` | Nothing saved about it | C |
| ☐ | S3-08 | Pasensya na po, may problema. Pakisubukan po ulit. | `assistant/lai_error.m4a` | Any unexpected failure | C |
| ☐ | S3-09 | Pasensya na po, hindi po ako makapagbibigay ng payo tungkol sa gamot. Mas mabuti pong tanungin ang inyong doktor o parmasyutiko. | `assistant/medical_refusal.m4a` | Medicine advice asked | C |
| ☐ | S3-10 | Mukhang kailangan po ninyo ng tulong. Pindutin po ang Tawagan ang pamilya o 911. | `assistant/urgent.m4a` | Urgent words heard | C |
| ☐ | S3-11 | Sige po, binubuksan ko. | `assistant/opening_screen.m4a` | "Buksan ang ..." | M |
| ☐ | S3-12 | Naitala ko na po. | `assistant/saved.m4a` | Medicine or family number saved | H |
| ☐ | S3-13 | Sige po, hindi ko itatala. | `assistant/cancelled.m4a` | "Hindi" to saving | H |
| ☐ | S3-14 | Nabura ko na po. | `assistant/deleted.m4a` | Memory deleted | H |
| ☐ | S3-15 | Napalitan ko na po. | `assistant/edited.m4a` | Memory changed | M |
| ☐ | S3-16 | Sige po, walang binago. | `assistant/unchanged.m4a` | "Hindi" to a change | H |
| ☐ | S3-17 | Sige po, binura ko na ang huling naitala. | `assistant/undone.m4a` | "Mali" in Basahin | M |
| ☐ | S3-18 | Ano po ang gusto ninyong ipaalala? | `assistant/ask_reminder_what.m4a` | Reminder without a task | H |
| ☐ | S3-19 | Lumipas na po ang petsang iyan, kaya hindi ko na ito ipapaalala. | `assistant/reminder_past.m4a` | Date is in the past | H |
| ☐ | S3-20 | Wala pong internet ngayon, kaya hindi ko pa po ito masagot. Pindutin po ang Subukan ulit kapag may internet na. | `assistant/offline_need_internet.m4a` | Offline question | C |
| ☐ | S3-21 | Hindi ko po makuha ang sagot ngayon. Pindutin po ang Subukan ulit. | `assistant/ai_failed.m4a` | Gemini failed | H |
| ☐ | S3-22 | Matagal po ang sagot ngayon, mahina po yata ang internet. Pindutin po ang Subukan ulit. | `assistant/ai_slow.m4a` | Gemini timed out | M |
| ☐ | S3-23 | Marami po ang nagtatanong ngayon. Pindutin po ang Subukan ulit mamaya. | `assistant/ai_busy.m4a` | Daily limit reached | M |
| ☐ | S3-24 | Hindi pa po naka-set ang online na sagot sa app na ito. Pakisabi po sa gumawa ng app. | `assistant/ai_not_configured.m4a` | Build has no key | L |
| ☐ | S3-25 | May problema po sa koneksyon ng online na sagot. Pakisabi po sa gumawa ng app. | `assistant/ai_key_problem.m4a` | Key rejected | L |
| ☐ | S3-26 | Mag-ingat po. May nakita pong posibleng scam sa mensaheng ito. Huwag po ibigay ang inyong PIN o OTP. | `assistant/scam_warning.m4a` | Scam found (Lai photo, Basahin) | C |
| ☐ | S3-27 | Mukhang label po ito ng gamot. Pindutin po ang Buksan sa Basahin para mabasa ang buong nakasulat. Para sa tamang pag-inom, tanungin po ang inyong doktor o parmasyutiko. | `assistant/photo_medicine_label.m4a` | Medicine photo sent to Lai | H |
| ☐ | S3-28 | Hindi ko po makita iyan sa larawan. Pindutin po ang Buksan sa Basahin para mabasa ang buong nakasulat. | `assistant/photo_not_found.m4a` | Answer not in the photo | M |

## Session 4. App commands and chat history

*Style: quick, light "Sige po". Keep the same energy on every line; they are heard one after another.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S4-01 | Sige po, pupunta na tayo sa Home. | `commands/cmd_nav_home.m4a` | "Punta sa Home" | M |
| ☐ | S4-02 | Sige po, pupunta na tayo sa Paalala. | `commands/cmd_nav_paalala.m4a` | "Buksan ang Paalala" | M |
| ☐ | S4-03 | Sige po, pupunta na tayo sa Sanayin. | `commands/cmd_nav_sanayin.m4a` | "Buksan ang Sanayin" | M |
| ☐ | S4-04 | Sige po, handa na po akong makinig. | `commands/cmd_nav_magsalita.m4a` | "Magsalita" | M |
| ☐ | S4-05 | Sige po, nandito na po tayo kay Lai. | `commands/cmd_nav_lai.m4a` | "Buksan si Lai" | M |
| ☐ | S4-06 | Sige po, binubuksan ko na ang Settings. | `commands/cmd_nav_settings.m4a` | "Buksan ang Settings" | M |
| ☐ | S4-07 | Sige po, babalik na tayo. | `commands/cmd_nav_back.m4a` | "Balik tayo" | M |
| ☐ | S4-08 | Sige po, ginawa ko nang mas maliwanag ang screen. | `commands/cmd_light_mode.m4a` | Light mode | M |
| ☐ | S4-09 | Sige po, inilipat ko na po sa dark mode. | `commands/cmd_dark_mode.m4a` | Dark mode | M |
| ☐ | S4-10 | Sige po, pinalaki ko na po nang kaunti ang mga letra. | `commands/cmd_text_bigger.m4a` | "Palakihin ang letra" | H |
| ☐ | S4-11 | Sige po, pinaliit ko na po nang kaunti ang mga letra. | `commands/cmd_text_smaller.m4a` | "Paliitin ang letra" | M |
| ☐ | S4-12 | Sige po, ibinalik ko na po sa normal ang laki ng mga letra. | `commands/cmd_text_reset.m4a` | Text size reset | M |
| ☐ | S4-13 | Nasa pinakamalaki na po ang laki ng mga letra. | `commands/cmd_text_at_max.m4a` | Already largest | M |
| ☐ | S4-14 | Nasa pinakamaliit na po ang laki ng mga letra. | `commands/cmd_text_at_min.m4a` | Already smallest | L |
| ☐ | S4-15 | Sige po, lalakasan ko na po ang boses ko. | `commands/cmd_volume_up.m4a` | "Lakasan ang boses" | H |
| ☐ | S4-16 | Sige po, hihinaan ko na po ang boses ko. | `commands/cmd_volume_down.m4a` | "Hinaan ang boses" | M |
| ☐ | S4-17 | Sige po, ibinalik ko na po sa normal ang lakas ng boses ko. | `commands/cmd_volume_reset.m4a` | Volume reset | M |
| ☐ | S4-18 | Nasa pinakamalakas na po ang boses ko. | `commands/cmd_volume_at_max.m4a` | Already loudest | M |
| ☐ | S4-19 | Nasa pinakamahina na po ang boses ko. | `commands/cmd_volume_at_min.m4a` | Already softest | L |
| ☐ | S4-20 | Sige po, bibilisan ko na po nang kaunti ang pagsasalita ko. | `commands/cmd_speed_up.m4a` | "Bilisan" | M |
| ☐ | S4-21 | Sige po, babagalan ko na po nang kaunti ang pagsasalita ko. | `commands/cmd_speed_down.m4a` | "Bagalan" | H |
| ☐ | S4-22 | Sige po, ibinalik ko na po sa normal ang bilis ng pagsasalita ko. | `commands/cmd_speed_reset.m4a` | Speed reset | M |
| ☐ | S4-23 | Nasa pinakamabilis na po ang pagsasalita ko. | `commands/cmd_speed_at_max.m4a` | Already fastest | L |
| ☐ | S4-24 | Nasa pinakamabagal na po ang pagsasalita ko. | `commands/cmd_speed_at_min.m4a` | Already slowest | M |
| ☐ | S4-25 | Gusto po ba ninyong palakihin ang mga letra, o gawing mas maliwanag ang screen? | `commands/cmd_clarify_visibility.m4a` | "Hindi ko makita" | H |
| ☐ | S4-26 | Alin po ang gusto ninyong ayusin: ang laki ng letra, lakas ng boses, o bilis ng pagsasalita? | `commands/cmd_clarify_follow_up.m4a` | "Pa", with no earlier command | M |
| ☐ | S4-27 | Hindi po ako sigurado kung alin ang gusto ninyong gawin. Pakiulit po? | `commands/cmd_clarify_ambiguous.m4a` | Unclear command | M |
| ☐ | S4-28 | Buburahin ko po ang usapang ito. Tama po ba? | `commands/confirm_delete_session.m4a` | Delete a chat | M |
| ☐ | S4-29 | Nabura ko na po ang usapan. | `commands/session_deleted.m4a` | Chat deleted | M |
| ☐ | S4-30 | Sige po, hindi ko buburahin. | `commands/session_kept.m4a` | "Hindi" to deleting | M |
| ☐ | S4-31 | Naka-pin na po ang usapan. | `commands/session_pinned.m4a` | Chat pinned | L |
| ☐ | S4-32 | Inalis ko na po ito sa pin. | `commands/session_unpinned.m4a` | Chat unpinned | L |
| ☐ | S4-33 | Naka-archive na po ang usapan. | `commands/session_archived.m4a` | Chat archived | L |
| ☐ | S4-34 | Ibinalik ko na po ang usapan. | `commands/session_unarchived.m4a` | Chat restored | L |
| ☐ | S4-35 | Napalitan ko na po ang pangalan. | `commands/session_renamed.m4a` | Chat renamed | L |
| ☐ | S4-36 | Hindi ko po ito nabago. Subukan po ulit. | `commands/session_change_failed.m4a` | Chat change failed | L |
| ☐ | S4-37 | Hindi ko po nabura ang usapan. Pakisubukan po ulit. | `commands/session_delete_failed.m4a` | Chat delete failed | L |
| ☐ | S4-38 | Hindi ko po mabuksan ang mga lumang usapan ngayon. | `commands/history_unavailable.m4a` | Old chat did not open | L |

## Session 5. Paalala and Sanayin

*Style: S5-01 to S5-11 are alarms. Clear, a little stronger, first words distinct, question rising at the end. Do not rush the medicine name. Practice lines (S5-18 on): playful and encouraging, never like a test.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S5-01 | Oras na po para uminom ng gamot. Nainom na po ba ninyo? | `reminders/alert_medicine.m4a` | Alarm, no specific name | C |
| ☐ | S5-02 | Oras na po para uminom ng Gamot sa umaga. Nainom na po ba ninyo ito? | `reminders/alert_medicine_umaga.m4a` | Alarm, suggested name | C |
| ☐ | S5-03 | Oras na po para uminom ng Gamot sa tanghali. Nainom na po ba ninyo ito? | `reminders/alert_medicine_tanghali.m4a` | Same | C |
| ☐ | S5-04 | Oras na po para uminom ng Gamot sa hapon. Nainom na po ba ninyo ito? | `reminders/alert_medicine_hapon.m4a` | Same | C |
| ☐ | S5-05 | Oras na po para uminom ng Gamot sa gabi. Nainom na po ba ninyo ito? | `reminders/alert_medicine_gabi.m4a` | Same | C |
| ☐ | S5-06 | Oras na po para uminom ng Gamot sa altapresyon. Nainom na po ba ninyo ito? | `reminders/alert_medicine_altapresyon.m4a` | Alarm, "Altapresyon" chip | C |
| ☐ | S5-07 | Oras na po para uminom ng Gamot sa diabetes. Nainom na po ba ninyo ito? | `reminders/alert_medicine_diabetes.m4a` | Alarm, "Diabetes" chip | C |
| ☐ | S5-08 | Oras na po para uminom ng Gamot sa vitamins. Nainom na po ba ninyo ito? | `reminders/alert_medicine_vitamins.m4a` | Alarm, "Vitamins" chip | C |
| ☐ | S5-09 | Oras na po para uminom ng Gamot sa ubo. Nainom na po ba ninyo ito? | `reminders/alert_medicine_ubo.m4a` | Alarm, "Ubo" chip | C |
| ☐ | S5-10 | Oras na po para sa inyong appointment. Nakapunta na po ba kayo? | `reminders/alert_appointment.m4a` | Alarm titled "appointment" | H |
| ☐ | S5-11 | Oras na po para sa inyong check-up. Nakapunta na po ba kayo? | `reminders/alert_check_up.m4a` | Alarm titled "check-up" | H |
| ☐ | S5-12 | Sige po, naitala ko na pong nakainom na kayo. | `reminders/reminder_confirmed_medicine.m4a` | "Oo" to a medicine | C |
| ☐ | S5-13 | Sige po, naitala ko na pong tapos na ito. | `reminders/reminder_confirmed_other.m4a` | "Oo" to another reminder | H |
| ☐ | S5-14 | Sige po, paaalalahanan ko po kayo ulit sa loob ng 10 minuto. *[sampung minuto]* | `reminders/reminder_snoozed.m4a` | "Hindi pa" or "Mamaya na" | C |
| ☐ | S5-15 | Sige po, hindi ko na po ito uulitin. Maaari po itong makita sa Home. | `reminders/reminder_given_up.m4a` | After three repeats | H |
| ☐ | S5-16 | Nasagot na po ang paalalang ito. | `reminders/reminder_already_answered.m4a` | Old notification tapped | M |
| ☐ | S5-17 | Hindi ko po naintindihan. Pindutin po ang Oo, Hindi pa o Mamaya na. | `reminders/reminder_not_understood.m4a` | Spoken answer unclear | H |
| ☐ | S5-18 | Magsanay po tayo sandali? | `reminders/practice_invite.m4a` | Practice opens; also the practice notification sound | H |
| ☐ | S5-19 | Sige po, magsasanay po tayo mamaya. | `reminders/practice_later.m4a` | "Mamaya na lang" | M |
| ☐ | S5-20 | Wala pa po tayong pagsasanayan ngayon. Salamat po. | `reminders/practice_nothing_due.m4a` | Nothing to practice | M |
| ☐ | S5-21 | Tama po! Magaling. | `reminders/practice_correct.m4a` | Right answer | H |
| ☐ | S5-22 | Tapos na po tayo. Salamat po! | `reminders/practice_done.m4a` | Practice finished | H |
| ☐ | S5-23 | Pasensya na po, may problema. Subukan po natin ulit mamaya. | `reminders/practice_error.m4a` | Practice failed | M |
| ☐ | S5-24 | Subukan po natin ulit. Ito po ay tungkol sa impormasyon tungkol sa inyo. | `reminders/practice_hint_info.m4a` | Hint, personal info | M |
| ☐ | S5-25 | Subukan po natin ulit. Ito po ay tungkol sa usapan. | `reminders/practice_hint_note.m4a` | Hint, conversation | M |
| ☐ | S5-26 | Subukan po natin ulit. Ito po ay tungkol sa lugar ng gamit. | `reminders/practice_hint_location.m4a` | Hint, item location | H |
| ☐ | S5-27 | Subukan po natin ulit. Ito po ay tungkol sa dokumento. | `reminders/practice_hint_document.m4a` | Hint, dated document | L |
| ☐ | S5-28 | Sige po, hindi ko na po ito idaragdag. | `reminders/pattern_declined.m4a` | "Hindi" to a suggested reminder | M |

## Session 6. Basahin, Library, Settings, Pakinggan

*Style: camera hints short and quick, because he is guiding a moving hand. S6-10, S6-11 and the erase questions: slow and serious.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S6-01 | Itapat po ang camera sa papel, gamot o text. Pindutin po ang Basahin kapag handa na. | `reading/basahin_intro.m4a` | Basahin opens | C |
| ☐ | S6-02 | Medyo madilim po. Bubuksan ko po ang ilaw. | `reading/hint_too_dark.m4a` | Too dark | H |
| ☐ | S6-03 | Ilapit pa po nang kaunti. | `reading/hint_too_far.m4a` | Too far | H |
| ☐ | S6-04 | Wala pa po akong makitang sulat. Itapat po sa papel. | `reading/hint_no_text.m4a` | No text seen | H |
| ☐ | S6-05 | Handa na po. Pindutin po ang Basahin. | `reading/hint_ready.m4a` | Ready to capture | H |
| ☐ | S6-06 | Hindi ko po mabuksan ang camera. Pumili na lang po ng litrato sa Gallery. | `reading/camera_unavailable.m4a` | Camera refused or failed | H |
| ☐ | S6-07 | Binabasa ko na po. | `reading/reading.m4a` | Photo taken | H |
| ☐ | S6-08 | Wala po akong nabasang sulat. Subukan po ulit, mas malapit at mas maliwanag. | `reading/no_text_found.m4a` | Empty result | H |
| ☐ | S6-09 | May problema po sa pagbasa. Subukan po ulit. | `reading/ocr_failed.m4a` | Reading failed | H |
| ☐ | S6-10 | Ayon po sa nakasulat: | `reading/label_intro.m4a` | Before a medicine label | C |
| ☐ | S6-11 | Para sa tamang pag-inom, tanungin po ang inyong doktor o parmasyutiko. | `reading/label_referral.m4a` | After a medicine label | C |
| ☐ | S6-12 | Tapos na po. Pindutin po ang Ulitin, Magtanong o I-save ito. | `reading/done_reading.m4a` | Paper finished | H |
| ☐ | S6-13 | Ano po ang gusto ninyong itanong tungkol sa papel? | `reading/ask_prompt.m4a` | "Magtanong" | H |
| ☐ | S6-14 | Hindi ko po makita iyan sa papel. Babasahin ko po ang buong nakasulat. | `reading/ask_not_found_offline.m4a` | Answer not on the paper | M |
| ☐ | S6-15 | Naka-lock po ito. Gamitin po ang fingerprint o PIN. | `reading/locked.m4a` | Locked Library or Settings action | H |
| ☐ | S6-16 | Hindi po tama. Subukan po ulit, o gamitin ang PIN. | `reading/unlock_failed.m4a` | Wrong PIN or fingerprint | H |
| ☐ | S6-17 | Hindi ko po ito na-save. Pakisubukan po ulit. | `reading/setting_not_saved.m4a` | A setting did not save | H |
| ☐ | S6-18 | Wala pa po akong numero ng kapamilya. Idagdag po ito sa Settings. | `reading/no_family_phone_yet.m4a` | Urgent alert on, no number | H |
| ☐ | S6-19 | Buburahin ko po ang lahat ng naitala sa AlalAi. Sigurado po ba kayo? | `reading/erase_confirm_1.m4a` | "Burahin lahat" | H |
| ☐ | S6-20 | Hindi na po ito maibabalik. Burahin na po ba talaga? | `reading/erase_confirm_2.m4a` | Second confirmation | H |
| ☐ | S6-21 | Nabura ko na po ang lahat. Magsisimula po tayo ulit. | `reading/erased.m4a` | Everything erased | H |
| ☐ | S6-22 | Nai-save na po ang usapan. | `reading/pakinggan_saved.m4a` | Transcript saved | M |
| ☐ | S6-23 | Wala pa pong naisulat na usapan. | `reading/pakinggan_nothing_to_save.m4a` | Nothing to save | M |
| ☐ | S6-24 | Hindi po puwedeng i-save ang usapan na may dose ng gamot. | `reading/pakinggan_dose_blocked.m4a` | Transcript has a dose | H |

## Session 7. Screen reader labels

*Style: even and neutral, like reading a list. Same volume on every line. Plays only when the speaker button on Home, Library, Mga Gamit or Profile is tapped.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S7-01 | Magandang umaga po | `screens/greet_morning.m4a` | Home (no name saved) speaker button | H |
| ☐ | S7-02 | Magandang hapon po | `screens/greet_afternoon.m4a` | Home speaker button | H |
| ☐ | S7-03 | Magandang gabi po | `screens/greet_evening.m4a` | Home speaker button | H |
| ☐ | S7-04 | Ano po ang maitutulong ko? | `screens/home_headline.m4a` | Home speaker button | H |
| ☐ | S7-05 | Ano ito? | `screens/ano_ito.m4a` | Home speaker button | H |
| ☐ | S7-06 | Basahin ito | `screens/ano_ito_hint.m4a` | Home speaker button | H |
| ☐ | S7-07 | Magsalita | `screens/magsalita.m4a` | Home speaker button | H |
| ☐ | S7-08 | Kausapin si Lai | `screens/kausapin_si_lai.m4a` | Home speaker button | H |
| ☐ | S7-09 | Ihanda ang AlalAi · 1 sa 4 *[isa sa apat]* | `screens/setup_tasks_1.m4a` | Home setup card speaker button | M |
| ☐ | S7-10 | Ihanda ang AlalAi · 2 sa 4 *[dalawa sa apat]* | `screens/setup_tasks_2.m4a` | Home setup card speaker button | M |
| ☐ | S7-11 | Ihanda ang AlalAi · 3 sa 4 *[tatlo sa apat]* | `screens/setup_tasks_3.m4a` | Home setup card speaker button | M |
| ☐ | S7-12 | Ihanda ang AlalAi · 4 sa 4 *[apat sa apat]* | `screens/setup_tasks_4.m4a` | Home setup card speaker button | M |
| ☐ | S7-13 | Idagdag ang inyong gamot | `screens/task_medicines.m4a` | Home setup card speaker button | M |
| ☐ | S7-14 | Para maipaalala ko po ang oras ng pag-inom. | `screens/task_medicines_sub.m4a` | Home setup card speaker button | M |
| ☐ | S7-15 | Ilagay ang numero ng kapamilya | `screens/task_family.m4a` | Home setup card speaker button | M |
| ☐ | S7-16 | Para matawagan sila sa isang pindot. | `screens/task_family_sub.m4a` | Home setup card speaker button | M |
| ☐ | S7-17 | Pumili ng oras ng pagsasanay | `screens/task_practice.m4a` | Home setup card speaker button | M |
| ☐ | S7-18 | 2 o 3 maikling tanong araw-araw. *[dalawa o tatlong]* | `screens/task_practice_sub.m4a` | Home setup card speaker button | M |
| ☐ | S7-19 | Ingatan ang inyong phone | `screens/task_phone_lock.m4a` | Home setup card speaker button | M |
| ☐ | S7-20 | Kung may kahati kayo sa phone. | `screens/task_phone_lock_sub.m4a` | Home setup card speaker button | M |
| ☐ | S7-21 | Simulan | `screens/simulan.m4a` | Home speaker button | M |
| ☐ | S7-22 | Mamaya na | `screens/mamaya_na.m4a` | Home speaker button | M |
| ☐ | S7-23 | Susunod na paalala | `screens/next_reminder.m4a` | Home speaker button | H |
| ☐ | S7-24 | Wala pa pong paalala. | `screens/no_reminder.m4a` | Home speaker button | H |
| ☐ | S7-25 | Sanayin ngayon | `screens/today_practice.m4a` | Home speaker button | M |
| ☐ | S7-26 | Tapos na po ang pagsasanay ngayon. | `screens/practice_done_today.m4a` | Home speaker button | M |
| ☐ | S7-27 | Hindi pa po nagsasanay ngayon. | `screens/practice_not_yet.m4a` | Home speaker button | M |
| ☐ | S7-28 | 1 tanong *[isang tanong]* | `screens/practice_questions_1.m4a` | Home speaker button | M |
| ☐ | S7-29 | 2 tanong *[dalawang tanong]* | `screens/practice_questions_2.m4a` | Home speaker button | M |
| ☐ | S7-30 | 3 tanong *[tatlong tanong]* | `screens/practice_questions_3.m4a` | Home speaker button | M |
| ☐ | S7-31 | Mga 1 minuto *[isang minuto]* | `screens/practice_minutes_1.m4a` | Home speaker button | M |
| ☐ | S7-32 | Mga 2 minuto *[dalawang minuto]* | `screens/practice_minutes_2.m4a` | Home speaker button | M |
| ☐ | S7-33 | Mga Gamit | `screens/features_title.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-34 | Piliin ang gusto ninyong gawin. | `screens/features_subtitle.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-35 | Basahin | `screens/basahin_title.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-36 | Bill, gamot, abiso, o text | `screens/basahin_hint.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-37 | Kamera o larawan | `screens/basahin_line.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-38 | Paalala | `screens/paalala_title.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-39 | Gamot, petsa, at home checks | `screens/paalala_hint.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-40 | Wala nang paalala ngayong araw | `screens/reminders_left_0.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-41 | 1 pa ngayong araw *[isa pa]* | `screens/reminders_left_1.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-42 | 2 pa ngayong araw *[dalawa pa]* | `screens/reminders_left_2.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-43 | 3 pa ngayong araw *[tatlo pa]* | `screens/reminders_left_3.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-44 | 4 pa ngayong araw *[apat pa]* | `screens/reminders_left_4.m4a` | Mga Gamit speaker button | L |
| ☐ | S7-45 | 5 pa ngayong araw *[lima pa]* | `screens/reminders_left_5.m4a` | Mga Gamit speaker button | L |
| ☐ | S7-46 | Sanayin | `screens/sanayin_title.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-47 | Maikling pagsasanay sa pag-alala | `screens/sanayin_hint.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-48 | Pakinggan | `screens/pakinggan_title.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-49 | Malaking teksto habang nagsasalita ang kausap | `screens/pakinggan_subtitle.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-50 | Puwede ring sabihin: “Lai, buksan ang Paalala.” | `screens/features_footer.m4a` | Mga Gamit speaker button | M |
| ☐ | S7-51 | Library | `screens/library_title.m4a` | Library speaker button | M |
| ☐ | S7-52 | Sa phone lang ninyo naka-save. | `screens/library_subtitle.m4a` | Library speaker button | M |
| ☐ | S7-53 | Wala pa pong naitala. Sabihin lang po kay Lai ang gusto ninyong tandaan. | `screens/library_empty.m4a` | Library, empty speaker button | H |
| ☐ | S7-54 | Walang tugma sa hinanap ninyo. | `screens/no_search_match.m4a` | Library search speaker button | M |
| ☐ | S7-55 | Ngayon | `screens/day_today.m4a` | Library heading speaker button | M |
| ☐ | S7-56 | Kahapon | `screens/day_yesterday.m4a` | Library heading speaker button | M |
| ☐ | S7-57 | Gamit | `screens/chip_gamit.m4a` | Library speaker button | M |
| ☐ | S7-58 | Bahay | `screens/chip_bahay.m4a` | Library speaker button | L |
| ☐ | S7-59 | Gamot | `screens/chip_gamot.m4a` | Library speaker button | M |
| ☐ | S7-60 | Usapan | `screens/chip_usapan.m4a` | Library speaker button | L |
| ☐ | S7-61 | Personal | `screens/chip_personal.m4a` | Library speaker button | L |
| ☐ | S7-62 | Dokumento | `screens/chip_dokumento.m4a` | Library speaker button | L |
| ☐ | S7-63 | Mga iskedyul ng gamot | `screens/library_medicines.m4a` | Library speaker button | M |
| ☐ | S7-64 | Walang katapusan (maintenance) | `screens/maintenance.m4a` | Library medicine row speaker button | M |
| ☐ | S7-65 | Profile | `screens/profile_title.m4a` | Profile speaker button | L |
| ☐ | S7-66 | Pamilya | `screens/pamilya_title.m4a` | Profile speaker button | L |
| ☐ | S7-67 | Wala pang kapamilya | `screens/family_none.m4a` | Profile speaker button | L |
| ☐ | S7-68 | Laki ng letra | `screens/settings_text.m4a` | Profile speaker button | L |
| ☐ | S7-69 | Maliit | `screens/size_small.m4a` | Profile speaker button | L |
| ☐ | S7-70 | Katamtaman | `screens/size_medium.m4a` | Profile (text size and voice speed) speaker button | L |
| ☐ | S7-71 | Malaki | `screens/size_large.m4a` | Profile speaker button | L |
| ☐ | S7-72 | Boses ni Lai | `screens/settings_voice_name.m4a` | Profile speaker button | L |
| ☐ | S7-73 | Mabagal | `screens/rate_slow.m4a` | Profile speaker button | L |
| ☐ | S7-74 | Mabilis | `screens/rate_fast.m4a` | Profile speaker button | L |
| ☐ | S7-75 | Itsura ng app | `screens/settings_theme.m4a` | Profile speaker button | L |
| ☐ | S7-76 | Sundin ang phone | `screens/theme_system.m4a` | Profile speaker button | L |
| ☐ | S7-77 | Maliwanag | `screens/theme_light.m4a` | Profile speaker button | L |
| ☐ | S7-78 | Madilim | `screens/theme_dark.m4a` | Profile speaker button | L |
| ☐ | S7-79 | Lock ng Library | `screens/settings_lock.m4a` | Profile speaker button | L |
| ☐ | S7-80 | Walang lock | `screens/lock_none.m4a` | Profile speaker button | L |
| ☐ | S7-81 | Fingerprint | `screens/lock_fingerprint.m4a` | Profile speaker button | L |
| ☐ | S7-82 | 4-digit na PIN *[four-digit]* | `screens/lock_pin.m4a` | Profile speaker button | L |
| ☐ | S7-83 | Terms at Privacy | `screens/settings_terms.m4a` | Profile speaker button | L |
| ☐ | S7-84 | Mababasa ang buong kasunduan | `screens/settings_terms_hint.m4a` | Profile speaker button | L |
| ☐ | S7-85 | Lahat ng setting | `screens/settings_all.m4a` | Profile speaker button | L |

## Session 8. Phrases, times and dates

*Style: these are joined together, so sound even. **Keep the voice level at the end of S8-01 to S8-31, as if more words follow.** Do not drop the pitch. S8-32 to S8-42: finish normally. From S8-43, follow the note above each table. Read each one three times and keep the most even take.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-01 | Ngayon po ay | `parts/part_ngayon_ay.m4a` | "Anong oras na?", "Anong araw ngayon?" | H |
| ☐ | S8-02 | May petsa po rito: huling araw ng bayad, | `parts/part_date_due.m4a` | Date found, bill | H |
| ☐ | S8-03 | May petsa po rito: check-up, | `parts/part_date_checkup.m4a` | Date found, check-up | H |
| ☐ | S8-04 | May petsa po rito: expiry, | `parts/part_date_expiry.m4a` | Date found, expiry | M |
| ☐ | S8-05 | May petsa po rito: petsa, | `parts/part_date_generic.m4a` | Date found, other | M |
| ☐ | S8-06 | Sige po, ipapaalala ko sa | `parts/part_ipapaalala_sa.m4a` | Reminder saved | H |
| ☐ | S8-07 | at sa | `parts/part_at_sa.m4a` | Two reminder dates | H |
| ☐ | S8-08 | Ano po ang gusto ninyong ipaalala sa | `parts/part_ano_ipaalala_sa.m4a` | Reminder has a time, no task | M |
| ☐ | S8-09 | Itatala ko po: | `parts/part_itatala_ko.m4a` | Medicine repeat-back | C |
| ☐ | S8-10 | Naitala ko po: | `parts/part_naitala_ko.m4a` | Medicine log saved | H |
| ☐ | S8-11 | nakainom na po kayo ng | `parts/part_nakainom_ng.m4a` | Medicine log and recall | H |
| ☐ | S8-12 | tuwing | `parts/part_tuwing.m4a` | Medicine times | C |
| ☐ | S8-13 | at | `parts/part_at.m4a` | "8:00 ng umaga at 8:00 ng gabi" | C |
| ☐ | S8-14 | Kaninang | `parts/part_kaninang.m4a` | Recall of today's medicine | H |
| ☐ | S8-15 | Mamayang | `parts/part_mamayang.m4a` | Home, next reminder | M |
| ☐ | S8-16 | Bukas, | `parts/part_bukas.m4a` | Home and Mga Gamit | M |
| ☐ | S8-17 | Ang susunod po ay sa | `parts/part_susunod_sa.m4a` | "Ano ang susunod na paalala?" | H |
| ☐ | S8-18 | May 1 paalala pa po kayo ngayong araw: *[May isang paalala]* | `parts/part_may_1.m4a` | Today's reminders | H |
| ☐ | S8-19 | May 2 paalala pa po kayo ngayong araw: *[May dalawang paalala]* | `parts/part_may_2.m4a` | Today's reminders | H |
| ☐ | S8-20 | May 3 paalala pa po kayo ngayong araw: *[May tatlong paalala]* | `parts/part_may_3.m4a` | Today's reminders | H |
| ☐ | S8-21 | Sige po! Naidagdag ko na sa Paalala ang inyong | `parts/part_naidagdag.m4a` | Suggested reminder accepted | M |
| ☐ | S8-22 | ngayong | `parts/part_ngayong.m4a` | Same sentence | M |
| ☐ | S8-23 | gamot | `parts/name_gamot.m4a` | Medicine names | C |
| ☐ | S8-24 | Gamot sa umaga | `parts/name_umaga.m4a` | Medicine names | C |
| ☐ | S8-25 | Gamot sa tanghali | `parts/name_tanghali.m4a` | Medicine names | C |
| ☐ | S8-26 | Gamot sa hapon | `parts/name_hapon.m4a` | Medicine names | C |
| ☐ | S8-27 | Gamot sa gabi | `parts/name_gabi.m4a` | Medicine names | C |
| ☐ | S8-28 | Gamot sa altapresyon | `parts/name_altapresyon.m4a` | Medicine names | C |
| ☐ | S8-29 | Gamot sa diabetes | `parts/name_diabetes.m4a` | Medicine names | C |
| ☐ | S8-30 | Gamot sa vitamins | `parts/name_vitamins.m4a` | Medicine names | C |
| ☐ | S8-31 | Gamot sa ubo | `parts/name_ubo.m4a` | Medicine names | C |
| ☐ | S8-32 | Tama po ba? | `parts/part_tama_po_ba.m4a` | Every repeat-back | C |
| ☐ | S8-33 | Gusto po ba ninyong paalalahanan ko kayo? | `parts/part_gusto_paalalahanan.m4a` | Date found | H |
| ☐ | S8-34 | po, itinala ninyo. | `parts/part_itinala_ninyo.m4a` | Recall of today's medicine | H |
| ☐ | S8-35 | araw-araw na walang katapusan. | `parts/part_walang_katapusan.m4a` | Medicine with no end | C |
| ☐ | S8-36 | sa loob ng 3 araw. *[tatlong araw]* | `parts/part_days_3.m4a` | Medicine duration | H |
| ☐ | S8-37 | sa loob ng 5 araw. *[limang araw]* | `parts/part_days_5.m4a` | Medicine duration | H |
| ☐ | S8-38 | sa loob ng 7 araw. *[pitong araw]* | `parts/part_days_7.m4a` | Medicine duration | H |
| ☐ | S8-39 | sa loob ng 10 araw. *[sampung araw]* | `parts/part_days_10.m4a` | Medicine duration | H |
| ☐ | S8-40 | sa loob ng 14 araw. *[labing-apat na araw]* | `parts/part_days_14.m4a` | Medicine duration | H |
| ☐ | S8-41 | sa loob ng 21 araw. *[dalawampu't isang araw]* | `parts/part_days_21.m4a` | Medicine duration | M |
| ☐ | S8-42 | sa loob ng 30 araw. *[tatlumpung araw]* | `parts/part_days_30.m4a` | Medicine duration | H |

### Whole hours

*One natural phrase each. Finish normally.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-43 | ala-una ng umaga | `parts/time_01_umaga.m4a` | A time on the hour | H |
| ☐ | S8-44 | alas-dos ng umaga | `parts/time_02_umaga.m4a` | A time on the hour | H |
| ☐ | S8-45 | alas-tres ng umaga | `parts/time_03_umaga.m4a` | A time on the hour | H |
| ☐ | S8-46 | alas-kuwatro ng umaga | `parts/time_04_umaga.m4a` | A time on the hour | H |
| ☐ | S8-47 | alas-singko ng umaga | `parts/time_05_umaga.m4a` | A time on the hour | H |
| ☐ | S8-48 | alas-sais ng umaga | `parts/time_06_umaga.m4a` | A time on the hour | H |
| ☐ | S8-49 | alas-siyete ng umaga | `parts/time_07_umaga.m4a` | A time on the hour | H |
| ☐ | S8-50 | alas-otso ng umaga | `parts/time_08_umaga.m4a` | A time on the hour | H |
| ☐ | S8-51 | alas-nuwebe ng umaga | `parts/time_09_umaga.m4a` | A time on the hour | H |
| ☐ | S8-52 | alas-diyes ng umaga | `parts/time_10_umaga.m4a` | A time on the hour | H |
| ☐ | S8-53 | alas-onse ng umaga | `parts/time_11_umaga.m4a` | A time on the hour | H |
| ☐ | S8-54 | alas-dose ng umaga | `parts/time_12_umaga.m4a` | A time on the hour | H |
| ☐ | S8-55 | alas-dose ng tanghali | `parts/time_12_tanghali.m4a` | A time on the hour | H |
| ☐ | S8-56 | ala-una ng hapon | `parts/time_01_hapon.m4a` | A time on the hour | H |
| ☐ | S8-57 | alas-dos ng hapon | `parts/time_02_hapon.m4a` | A time on the hour | H |
| ☐ | S8-58 | alas-tres ng hapon | `parts/time_03_hapon.m4a` | A time on the hour | H |
| ☐ | S8-59 | alas-kuwatro ng hapon | `parts/time_04_hapon.m4a` | A time on the hour | H |
| ☐ | S8-60 | alas-singko ng hapon | `parts/time_05_hapon.m4a` | A time on the hour | H |
| ☐ | S8-61 | alas-sais ng gabi | `parts/time_06_gabi.m4a` | A time on the hour | H |
| ☐ | S8-62 | alas-siyete ng gabi | `parts/time_07_gabi.m4a` | A time on the hour | H |
| ☐ | S8-63 | alas-otso ng gabi | `parts/time_08_gabi.m4a` | A time on the hour | H |
| ☐ | S8-64 | alas-nuwebe ng gabi | `parts/time_09_gabi.m4a` | A time on the hour | H |
| ☐ | S8-65 | alas-diyes ng gabi | `parts/time_10_gabi.m4a` | A time on the hour | H |
| ☐ | S8-66 | alas-onse ng gabi | `parts/time_11_gabi.m4a` | A time on the hour | H |

### Hours that continue into minutes

*Voice stays level: "alas-otso" ... "kinse".*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-67 | ala-una | `parts/hour_01.m4a` | A time with minutes | H |
| ☐ | S8-68 | alas-dos | `parts/hour_02.m4a` | A time with minutes | H |
| ☐ | S8-69 | alas-tres | `parts/hour_03.m4a` | A time with minutes | H |
| ☐ | S8-70 | alas-kuwatro | `parts/hour_04.m4a` | A time with minutes | H |
| ☐ | S8-71 | alas-singko | `parts/hour_05.m4a` | A time with minutes | H |
| ☐ | S8-72 | alas-sais | `parts/hour_06.m4a` | A time with minutes | H |
| ☐ | S8-73 | alas-siyete | `parts/hour_07.m4a` | A time with minutes | H |
| ☐ | S8-74 | alas-otso | `parts/hour_08.m4a` | A time with minutes | H |
| ☐ | S8-75 | alas-nuwebe | `parts/hour_09.m4a` | A time with minutes | H |
| ☐ | S8-76 | alas-diyes | `parts/hour_10.m4a` | A time with minutes | H |
| ☐ | S8-77 | alas-onse | `parts/hour_11.m4a` | A time with minutes | H |
| ☐ | S8-78 | alas-dose | `parts/hour_12.m4a` | A time with minutes | H |

### Half hour and parts of the day

*"y medya" stays level; the parts of the day finish normally.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-79 | y medya | `parts/num_half.m4a` | A time with minutes | H |
| ☐ | S8-80 | ng umaga | `parts/day_part_umaga.m4a` | A time with minutes | H |
| ☐ | S8-81 | ng tanghali | `parts/day_part_tanghali.m4a` | A time with minutes | H |
| ☐ | S8-82 | ng hapon | `parts/day_part_hapon.m4a` | A time with minutes | H |
| ☐ | S8-83 | ng gabi | `parts/day_part_gabi.m4a` | A time with minutes | H |

### Numbers 1–59

*Voice stays level.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-84 | uno | `parts/num_01.m4a` | Minutes and dates | H |
| ☐ | S8-85 | dos | `parts/num_02.m4a` | Minutes and dates | H |
| ☐ | S8-86 | tres | `parts/num_03.m4a` | Minutes and dates | H |
| ☐ | S8-87 | kuwatro | `parts/num_04.m4a` | Minutes and dates | H |
| ☐ | S8-88 | singko | `parts/num_05.m4a` | Minutes and dates | H |
| ☐ | S8-89 | sais | `parts/num_06.m4a` | Minutes and dates | H |
| ☐ | S8-90 | siyete | `parts/num_07.m4a` | Minutes and dates | H |
| ☐ | S8-91 | otso | `parts/num_08.m4a` | Minutes and dates | H |
| ☐ | S8-92 | nuwebe | `parts/num_09.m4a` | Minutes and dates | H |
| ☐ | S8-93 | diyes | `parts/num_10.m4a` | Minutes and dates | H |
| ☐ | S8-94 | onse | `parts/num_11.m4a` | Minutes and dates | H |
| ☐ | S8-95 | dose | `parts/num_12.m4a` | Minutes and dates | H |
| ☐ | S8-96 | trese | `parts/num_13.m4a` | Minutes and dates | H |
| ☐ | S8-97 | katorse | `parts/num_14.m4a` | Minutes and dates | H |
| ☐ | S8-98 | kinse | `parts/num_15.m4a` | Minutes and dates | H |
| ☐ | S8-99 | disisais | `parts/num_16.m4a` | Minutes and dates | H |
| ☐ | S8-100 | disisiyete | `parts/num_17.m4a` | Minutes and dates | H |
| ☐ | S8-101 | disiotso | `parts/num_18.m4a` | Minutes and dates | H |
| ☐ | S8-102 | disinuwebe | `parts/num_19.m4a` | Minutes and dates | H |
| ☐ | S8-103 | bente | `parts/num_20.m4a` | Minutes and dates | H |
| ☐ | S8-104 | bente-uno | `parts/num_21.m4a` | Minutes and dates | H |
| ☐ | S8-105 | bente-dos | `parts/num_22.m4a` | Minutes and dates | H |
| ☐ | S8-106 | bente-tres | `parts/num_23.m4a` | Minutes and dates | H |
| ☐ | S8-107 | bente-kuwatro | `parts/num_24.m4a` | Minutes and dates | H |
| ☐ | S8-108 | bente-singko | `parts/num_25.m4a` | Minutes and dates | H |
| ☐ | S8-109 | bente-sais | `parts/num_26.m4a` | Minutes and dates | H |
| ☐ | S8-110 | bente-siyete | `parts/num_27.m4a` | Minutes and dates | H |
| ☐ | S8-111 | bente-otso | `parts/num_28.m4a` | Minutes and dates | H |
| ☐ | S8-112 | bente-nuwebe | `parts/num_29.m4a` | Minutes and dates | H |
| ☐ | S8-113 | treinta | `parts/num_30.m4a` | Minutes and dates | H |
| ☐ | S8-114 | treinta'y uno | `parts/num_31.m4a` | Minutes and dates | H |
| ☐ | S8-115 | treinta'y dos | `parts/num_32.m4a` | Minutes and dates | M |
| ☐ | S8-116 | treinta'y tres | `parts/num_33.m4a` | Minutes and dates | M |
| ☐ | S8-117 | treinta'y kuwatro | `parts/num_34.m4a` | Minutes and dates | M |
| ☐ | S8-118 | treinta'y singko | `parts/num_35.m4a` | Minutes and dates | M |
| ☐ | S8-119 | treinta'y sais | `parts/num_36.m4a` | Minutes and dates | M |
| ☐ | S8-120 | treinta'y siyete | `parts/num_37.m4a` | Minutes and dates | M |
| ☐ | S8-121 | treinta'y otso | `parts/num_38.m4a` | Minutes and dates | M |
| ☐ | S8-122 | treinta'y nuwebe | `parts/num_39.m4a` | Minutes and dates | M |
| ☐ | S8-123 | kuwarenta | `parts/num_40.m4a` | Minutes and dates | M |
| ☐ | S8-124 | kuwarenta'y uno | `parts/num_41.m4a` | Minutes and dates | M |
| ☐ | S8-125 | kuwarenta'y dos | `parts/num_42.m4a` | Minutes and dates | M |
| ☐ | S8-126 | kuwarenta'y tres | `parts/num_43.m4a` | Minutes and dates | M |
| ☐ | S8-127 | kuwarenta'y kuwatro | `parts/num_44.m4a` | Minutes and dates | M |
| ☐ | S8-128 | kuwarenta'y singko | `parts/num_45.m4a` | Minutes and dates | M |
| ☐ | S8-129 | kuwarenta'y sais | `parts/num_46.m4a` | Minutes and dates | M |
| ☐ | S8-130 | kuwarenta'y siyete | `parts/num_47.m4a` | Minutes and dates | M |
| ☐ | S8-131 | kuwarenta'y otso | `parts/num_48.m4a` | Minutes and dates | M |
| ☐ | S8-132 | kuwarenta'y nuwebe | `parts/num_49.m4a` | Minutes and dates | M |
| ☐ | S8-133 | singkuwenta | `parts/num_50.m4a` | Minutes and dates | M |
| ☐ | S8-134 | singkuwenta'y uno | `parts/num_51.m4a` | Minutes and dates | M |
| ☐ | S8-135 | singkuwenta'y dos | `parts/num_52.m4a` | Minutes and dates | M |
| ☐ | S8-136 | singkuwenta'y tres | `parts/num_53.m4a` | Minutes and dates | M |
| ☐ | S8-137 | singkuwenta'y kuwatro | `parts/num_54.m4a` | Minutes and dates | M |
| ☐ | S8-138 | singkuwenta'y singko | `parts/num_55.m4a` | Minutes and dates | M |
| ☐ | S8-139 | singkuwenta'y sais | `parts/num_56.m4a` | Minutes and dates | M |
| ☐ | S8-140 | singkuwenta'y siyete | `parts/num_57.m4a` | Minutes and dates | M |
| ☐ | S8-141 | singkuwenta'y otso | `parts/num_58.m4a` | Minutes and dates | M |
| ☐ | S8-142 | singkuwenta'y nuwebe | `parts/num_59.m4a` | Minutes and dates | M |

### Days

*Voice stays level.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-143 | Lunes | `parts/weekday_1.m4a` | A date | H |
| ☐ | S8-144 | Martes | `parts/weekday_2.m4a` | A date | H |
| ☐ | S8-145 | Miyerkules | `parts/weekday_3.m4a` | A date | H |
| ☐ | S8-146 | Huwebes | `parts/weekday_4.m4a` | A date | H |
| ☐ | S8-147 | Biyernes | `parts/weekday_5.m4a` | A date | H |
| ☐ | S8-148 | Sabado | `parts/weekday_6.m4a` | A date | H |
| ☐ | S8-149 | Linggo | `parts/weekday_7.m4a` | A date | H |

### Months

*Voice stays level.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-150 | Enero | `parts/month_01.m4a` | A date | H |
| ☐ | S8-151 | Pebrero | `parts/month_02.m4a` | A date | H |
| ☐ | S8-152 | Marso | `parts/month_03.m4a` | A date | H |
| ☐ | S8-153 | Abril | `parts/month_04.m4a` | A date | H |
| ☐ | S8-154 | Mayo | `parts/month_05.m4a` | A date | H |
| ☐ | S8-155 | Hunyo | `parts/month_06.m4a` | A date | H |
| ☐ | S8-156 | Hulyo | `parts/month_07.m4a` | A date | H |
| ☐ | S8-157 | Agosto | `parts/month_08.m4a` | A date | H |
| ☐ | S8-158 | Setyembre | `parts/month_09.m4a` | A date | H |
| ☐ | S8-159 | Oktubre | `parts/month_10.m4a` | A date | H |
| ☐ | S8-160 | Nobyembre | `parts/month_11.m4a` | A date | H |
| ☐ | S8-161 | Disyembre | `parts/month_12.m4a` | A date | H |

### Years

*Finish normally.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-162 | dos mil bente-sais | `parts/year_2026.m4a` | A date with its year | M |
| ☐ | S8-163 | dos mil bente-siyete | `parts/year_2027.m4a` | A date with its year | M |
| ☐ | S8-164 | dos mil bente-otso | `parts/year_2028.m4a` | A date with its year | M |
| ☐ | S8-165 | dos mil bente-nuwebe | `parts/year_2029.m4a` | A date with its year | M |
| ☐ | S8-166 | dos mil treinta | `parts/year_2030.m4a` | A date with its year | M |

### Medicine taken on an earlier day

*Voice stays level.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S8-167 | Kahapon ng | `parts/part_kahapon_ng.m4a` | Recall of yesterday's medicine | H |
| ☐ | S8-168 | Noong | `parts/part_noong.m4a` | Recall of medicine 2 or 3 days ago | H |

Example of a join: "Sige po, ipapaalala ko sa Lunes, Nobyembre 30, 8:15 ng umaga." = `part_ipapaalala_sa` + `weekday_1` + `month_11` + `num_30` + `hour_08` + `num_15` + `day_part_umaga`.

## Session 9. Notification sounds and consent

*Style: N-lines are heard from another room. Clear and a little louder, still kind. Consent: the slowest reading of all, one clip per paragraph, a full breath between sentences. **Record the consent only after the adviser approves the final text**; the text below is today's.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S9-01 | Oras na po ng gamot | `notifications/notif_medicine.m4a` | Medicine notification arrives | H |
| ☐ | S9-02 | Paalala po | `notifications/notif_reminder.m4a` | Other reminder notification arrives | H |
| ☐ | S9-03 | Ang AlalAi ay isang app. Si Lai ay hindi tao at hindi doktor. Hindi ito medical device. | `consent/consent_1.m4a` | New "Pakinggan" button on the consent step and Terms page | H |
| ☐ | S9-04 | Binabasa nito nang malakas ang papel, gamot at text, tinatandaan ang mga sinasabi ninyo, at nagpapaalala sa tamang oras. | `consent/consent_2.m4a` | Next paragraph | H |
| ☐ | S9-05 | Lahat ng naitala ay nasa teleponong ito lang, naka-encrypt. | `consent/consent_3.m4a` | Next paragraph | H |
| ☐ | S9-06 | Hindi itinatabi ang inyong boses. Hindi ipinapadala ang mga litrato. | `consent/consent_4.m4a` | Next paragraph | H |
| ☐ | S9-07 | Kapag may internet, ang ilang tanong ay ipinapadala bilang text sa libreng AI ng Google (Gemini). Bago ipadala, tinatakpan ang mga pangalan, numero ng telepono, account number, address at email. Maaaring gamitin ng Google ang text na ito para pagbutihin ang kanilang serbisyo, mabasa ito ng kanilang tauhan, at maproseso ito sa labas ng Pilipinas. Maaari ninyong patayin ang "Gamitin ang online AI". | `consent/consent_5.m4a` | Next paragraph | H |
| ☐ | S9-08 | Ang pagkilala sa boses ng telepono ay serbisyo rin ng Google. | `consent/consent_6.m4a` | Next paragraph | H |
| ☐ | S9-09 | Opsyonal ang Ulat sa Pamilya: kailangan ang pahintulot ninyong dalawa, ang mga piniling bagay lang ang ibinabahagi, at binubura ito pagkalipas ng 30 araw. Ang Urgent Alert ay SMS sa isang kapamilya; hindi ito emergency service at maaaring maantala. | `consent/consent_7.m4a` | Next paragraph | H |
| ☐ | S9-10 | Hindi nagbibigay ang AlalAi ng payo tungkol sa gamot o sakit. | `consent/consent_8.m4a` | Next paragraph | H |
| ☐ | S9-11 | May karapatan kayo sa ilalim ng Data Privacy Act. Maaari ninyong burahin ang lahat anumang oras sa Profile > Burahin lahat. *[sa Profile, Burahin lahat]* | `consent/consent_9.m4a` | Next paragraph | H |

## Session 10. Voice model training (never played in the app)

*These teach the model the free-text sentences. They are the app's own templates filled with invented examples; no real person's data. Read naturally, as in session 3.*

| ✓ | No. | Read this | File | Plays when | Pri |
|---|---|---|---|---|---|
| ☐ | S10-01 | Naitala ko po: salamin, nasa ibabaw ng ref. | `train_01.wav` | Training only, never played | - |
| ☐ | S10-02 | Naitala ko po: susi ng bahay, nasa bulsa ng asul na bag. | `train_02.wav` | Training only, never played | - |
| ☐ | S10-03 | Itatala ko po: titulo ng lupa, nasa ilalim ng aparador. Tama po ba? | `train_03.wav` | Training only, never played | - |
| ☐ | S10-04 | Itatala ko po: gripo sa kusina, nakasara. Tama po ba? | `train_04.wav` | Training only, never played | - |
| ☐ | S10-05 | Buburahin ko po: payong, nasa likod ng pinto. Tama po ba? | `train_05.wav` | Training only, never played | - |
| ☐ | S10-06 | Papalitan ko po ito ng: pitaka, nasa kahon ng sapatos. Tama po ba? | `train_06.wav` | Training only, never played | - |
| ☐ | S10-07 | Ang tsinelas po ay nasa tabi ng hagdan. | `train_07.wav` | Training only, never played | - |
| ☐ | S10-08 | Ang kalan po ay napatay. | `train_08.wav` | Training only, never played | - |
| ☐ | S10-09 | Ang gate po ay naka-lock. | `train_09.wav` | Training only, never played | - |
| ☐ | S10-10 | Ipapaalala ko po sa Biyernes, Hunyo dose, alas-tres ng hapon: magbayad ng kuryente. Tama po ba? | `train_10.wav` | Training only, never played | - |
| ☐ | S10-11 | Ipapaalala ko po sa Miyerkules, Agosto bente-singko, alas-nuwebe ng umaga: bumili ng bigas at gulay. Tama po ba? | `train_11.wav` | Training only, never played | - |
| ☐ | S10-12 | Paalala po: Oras na para diligan ang mga halaman. Nagawa na po ba ninyo? | `train_12.wav` | Training only, never played | - |
| ☐ | S10-13 | Oras na po para tawagan si Jun. Natawagan na po ba ninyo siya? | `train_13.wav` | Training only, never played | - |
| ☐ | S10-14 | Oras na po para pumunta sa simbahan. Natuloy po ba kayo? | `train_14.wav` | Training only, never played | - |
| ☐ | S10-15 | Oras na po para uminom ng maintenance. Nainom na po ba ninyo ito? | `train_15.wav` | Training only, never played | - |
| ☐ | S10-16 | Anong petsa at oras po ninyo gustong ipaalala: magpa-check-up sa mata? | `train_16.wav` | Training only, never played | - |
| ☐ | S10-17 | Nasaan po ang hearing aid? | `train_17.wav` | Training only, never played | - |
| ☐ | S10-18 | Ano po ang pangalan ng alagang aso? | `train_18.wav` | Training only, never played | - |
| ☐ | S10-19 | Kailan po ang binyag ng apo? | `train_19.wav` | Training only, never played | - |
| ☐ | S10-20 | Ano po ang naitala ninyo tungkol sa handaan? | `train_20.wav` | Training only, never played | - |
| ☐ | S10-21 | Ayos lang po. Ang itinala ninyo: nasa drawer ng lamesa | `train_21.wav` | Training only, never played | - |
| ☐ | S10-22 | Medyo matagal na po ito, noong Sabado, Oktubre diyes. | `train_22.wav` | Training only, never played | - |
| ☐ | S10-23 | Ayon po sa nakasulat: bayaran bago mag-ikalima ng buwan. | `train_23.wav` | Training only, never played | - |
| ☐ | S10-24 | Nabasa ko po ang larawan: paunawa mula sa barangay. Itanong po ninyo kung may gusto kayong malaman tungkol dito. | `train_24.wav` | Training only, never played | - |
| ☐ | S10-25 | Narinig ko po: magandang umaga. | `train_25.wav` | Training only, never played | - |
| ☐ | S10-26 | Magandang umaga, Lola Rosa. | `train_26.wav` | Training only, never played | - |
| ☐ | S10-27 | Magandang hapon, Lolo Felix. | `train_27.wav` | Training only, never played | - |
| ☐ | S10-28 | Masarap po ang sinigang kapag maasim at mainit. Maglagay po ng kangkong, labanos at sitaw. | `train_28.wav` | Training only, never played | - |
| ☐ | S10-29 | Maulan po kapag tag-ulan, kaya magdala po ng payong at jacket. | `train_29.wav` | Training only, never played | - |
| ☐ | S10-30 | Si Jose Rizal po ay ipinanganak sa Calamba, Laguna. | `train_30.wav` | Training only, never played | - |

## Voice consent form (draft, the adviser reviews it before anyone signs)

> I agree to have my voice recorded for the AlalAi app and thesis. I understand and agree that:
>
> 1. My recordings will be played inside the AlalAi app on Android and iOS.
> 2. My recordings will be used to train a computer voice model that can say new sentences in my voice, inside AlalAi only.
> 3. My recordings and the voice model will not be used, sold or shared for anything else without a new written consent from me.
> 4. The original recordings are kept in one encrypted drive and one backup, held by: ______________________
> 5. A person who has the app installed could copy the audio files out of it. The team cannot fully prevent this.
> 6. I can withdraw at any time. The team will then delete my recordings and the voice model, and the next version of the app will not use my voice. Copies already installed on phones keep it until they are updated.
>
> Voice recordings: ☐ Yes ☐ No   Voice model: ☐ Yes ☐ No
>
> Name, signature, date: ______________________   Witness: ______________________

If the voice owner agrees to recordings but not to the model, sessions 1 to 9 still go ahead and session 10 is skipped.
