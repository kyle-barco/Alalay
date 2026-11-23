---
name: alalay-safety-and-voice
description: Alalay's user-facing rules for everything the app says or does to a senior — Filipino replies with "po" in at most three sentences, captions plus vibration for every spoken output, repeat-back before every save, edit or delete, never guessing, no medical advice or doses anywhere, urgent-word handling, and privacy. Use this whenever you write or review any spoken reply, caption, ReplyTemplates or StringsFil text, ConfirmCard or quick-reply flow, SafetyRules or intent handling, medicine or reminder text, urgent-call UI, or anything that saves user data or sends text to Gemini in the Alalay app — even if the task only says "add the recall reply", "handle 'Nakainom na ako'" or "make the chatbot answer questions".
---

# Alalay safety and voice

Alalay's users are Filipino seniors, many with poor near vision, some hard of hearing, and on
maintenance medicines. Requirements CC-01 to CC-07 apply to every module, and the panel
tests them literally. CC-05, for example, requires a refusal on 100% of guarded phrases. The
rules below exist because a wrong answer here can mean a missed or doubled medicine. They
also keep the project inside Google's Gemini terms, which bar medical advice.

## Every utterance goes through the same pipeline

```
speech text (or typed text)
  1. SafetyRules.check(text)                      ← pure Dart, offline, runs FIRST
       urgent   → show UrgentCallSheet + say(ReplyTemplates.urgent)  [CH-11, < 1 s]
       medical  → say(ReplyTemplates.medicalRefusal)                 [CC-05]
       (urgent wins if both match; stop here, with no AI call and nothing saved)
  2. Intent: OfflineIntentParser first or Gemini (see gemini-firebase-ai-logic)
       → AiJsonValidator → ParsedIntent
     Gemini may still return medical_advice/urgent → same handling as step 1
  3. Write intents (save/edit/delete/reminder/medicine log)
       → hold as pending → ConfirmCard + say(repeat-back, FeedbackPattern.confirm)
       → "Oo": write, then say(ReplyTemplates.saved) / "Hindi": say(cancelled)   [CC-03]
  4. Read intents (recall, document question)
       → answer only from SQLite or the OCR text, else ReplyTemplates.notFound   [CC-04]
```

Keep SafetyRules **before** the AI and independent of it. A network failure must never
switch off the safety net (CC-07). Urgent detection must not await anything slow: show the
sheet first, then speak.

## Writing what Alalay says (CC-01, CC-02, NF-13)

- **All spoken text lives in `lib/utils/reply_templates.dart`**, and all on-screen labels in
  `lib/utils/strings_fil.dart`. Do not inline replies in controllers or views. Templates
  make Alalay sound the same online and offline, cost nothing, and can be checked.
- Use **"po"** and **at most three short sentences**. Use everyday Filipino as spoken in
  Barangay Malagasang 1-G, not textbook Tagalog: "Pindutin po ang Oo", not
  "Pakipindot ang butones na nagsasaad ng pagsang-ayon". Taglish words people actually use
  (ref, Settings, OTP) are fine.
- Name buttons **exactly** as they are labeled on screen ("Pindutin po ang Tawagan ang
  pamilya"), so the senior can match what they hear to what they see.
- Format times with `ReplyTemplates.clockPhrase` ("8:00 ng umaga"), dates with `monthDay` or
  `dayName`, and money with `peso`. Never say ISO dates or 24-hour times.
- Only two kinds of reply may be phrased by Gemini (call 3): **everyday questions** and
  **document answers**. Save, recall, reminder, refusal and urgent replies always come from
  fixed templates.
- After changing templates, run the checker from the project root:
  `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py`. It flags any
  complete reply without "po", with more than three sentences, or that looks like a dose. Use
  `--no-po` for an English templates file (SU-01 allows English, which does not use "po").

## Nothing is sound-only (CC-01)

- Speak only through `SpokenReplyMixin.say(text, pattern: …)`. It sets the caption, starts
  the vibration pattern and speaks, all in one call. Calling `tts.speak` directly skips the
  caption and vibration and breaks CC-01.
- Pick the `FeedbackPattern` that matches the meaning: `reply`, `confirm` (a yes/no question),
  `success`, `error`, and the reminder patterns per type (medicine and appointment must
  differ, PA-02). Add a pattern to the enum rather than reusing a wrong one.
- Show the caption at the calibrated text size. It follows from the app-wide `textScaler`, so
  do not hard-code font sizes that ignore it. Reminders also flash the screen.
- Every spoken reply offers **Ulitin** and **Mas mabagal** (`repeatCaption()` /
  `repeatSlower()`). Put them in the quick-reply bar on any screen that speaks.
- Push-to-talk shows **"Narinig ko po: …"** from partial results before acting (CH-02), so the
  senior can catch a mishearing.

## Confirm before saving (CC-03)

No row in `memories` or `reminders` is inserted, updated or deleted until the senior says or
taps "Oo" in answer to a repeat-back. This applies whatever the source: chat, Basahin's
"I-save ito", a date offered as a reminder, an edit in Mga Alaala, or "Mali, nasa mesa pala".

- Repeat back the **parsed** values, not the raw transcript. "Itatala ko po: salamin, nasa
  ibabaw ng ref. Tama po ba?" (`ReplyTemplates.confirmSave`). This is the main defence
  against Gemini misreading Taglish.
- Deletes use `confirmDelete`. "Burahin lahat" in Settings needs **two** confirmations (SE-02).
- In tests, assert that the table is unchanged after the repeat-back, changed after "Oo" and
  unchanged after "Hindi".
- Exception: answers to Paalala reminders ("Oo", "Hindi pa", "Mamaya na") and Sanayin answers
  are themselves the senior's confirmation. They are logged directly.

## Never guess (CC-04)

- Recall returns the **most recent** matching record and its time ("Kaninang 8:15 ng umaga
  po, itinala ninyo…"). If the record is more than 3 days old, add "Medyo matagal na po ito,
  noong <day>." This is already built into `ReplyTemplates.recall`.
- If nothing matches, reply exactly `ReplyTemplates.notFound` ("Wala pa po akong naitalang
  tungkol diyan."). Never fill the gap with a plausible answer or with Gemini's general
  knowledge about the senior's life.
- Document answers must carry a `quotedLine` that the app finds in the OCR text (fuzzy match).
  If it is not found, read the relevant text or say it was not found.
- Sanayin questions come only from fixed templates filled with a saved memory. No AI.

## No medical advice, no doses (CC-05, SU-04, BA-09, PA-09)

- There is **no dose field anywhere**: not in the schema, models, forms, reminders or replies.
  `MedicineEntry.validate()` rejects names that contain a dose (`dosePattern`). Keep that
  check on every new path where a medicine name enters the app.
- Never compute, state, convert or change a dose. Never diagnose. Never recommend a medicine.
  Never say whether two medicines can be taken together.
- Medicine labels in Basahin are read **word for word** with `ReplyTemplates.readLabel(...)`,
  which ends with the doctor or pharmacist referral. If the senior asks "ilang tableta?" about
  a scanned box, answer with the label's own words plus the referral, not an interpretation.
- Medicine reminders say the medicine name and ask whether it was taken. Nothing more.
- The Gemini system instruction repeats this rule as a **second** layer, and `medical_advice`
  is one of its intents. The first layer is always the offline `SafetyRules`.
- Test against `references/guarded-phrases.md`. It lists urgent and medical phrases in
  Filipino, English and Taglish, plus **near-misses** that must not be blocked ("Nakainom na
  ako", "Paalalahanan mo ako uminom…"). A keyword list that blocks those breaks CH-09 and
  PA-06, which are also Must requirements.

## Urgent words (CH-11)

- Show `UrgentCallSheet` with two large buttons: **"Tawagan ang pamilya"** (`tel:` +
  `settings.familyPhone`) and **"911"**. Use `url_launcher` with a `tel:` URI, which opens the
  dialer. Never use `CALL_PHONE` or anything that dials automatically.
- If no family number is saved, still show 911, and show the family button disabled with a
  caption explaining how to add the number in Settings.
- The sheet must appear within 1 second, offline. Do not wait for TTS to finish before
  showing it.

## Private by default (CC-06, NF-09, NF-10)

- **No audio files.** `speech_to_text` streams to the recognizer and keeps nothing. Do not add
  any recorder or "save the clip for debugging" feature.
- **No photos leave the phone.** Delete Basahin's temporary capture right after OCR (BA-03),
  including on the error path (`try/finally`).
- **Minimum text to the AI**: intent calls get the transcript plus the last three turns plus
  the date. Document calls get the OCR text plus the question. Phrasing calls get only the
  retrieved records. Never send the whole memory store, the family phone number, or the
  participant code.
- `ai_interactions` logs task, path, intent, latency and success. It logs transcript or
  document text **only** when the researcher test mode is on.

## Review checklist

Before calling user-facing work done, confirm each of these:
- [ ] Every new spoken string is in `ReplyTemplates` and passes `check_replies.py`
- [ ] Every speak goes through `say()` with a fitting `FeedbackPattern`; Ulitin and Mas mabagal are available
- [ ] Every write path has a repeat-back and writes only on "Oo" (and there is a test for it)
- [ ] Unmatched lookups return `notFound`, never an invented answer
- [ ] SafetyRules runs before any AI call on this path; guarded and near-miss phrases are tested
- [ ] No dose appears in any field, reminder or reply
- [ ] No audio is stored, the temp image is deleted, and only the minimum text is sent to Gemini
