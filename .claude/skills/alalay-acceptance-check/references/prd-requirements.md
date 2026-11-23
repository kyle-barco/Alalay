# Alalay PRD: requirements and acceptance criteria

Transcribed from "Alalay Product Requirements Document" (Nov 23, 2026, research group2).
Priority: **Must** (needed for the study), **Should** (strongly wanted), **Could** (if time allows).
The panel checks each phase against these criteria, so cite the IDs exactly.

## Contents
1. Sprint / phase plan
2. Cross-cutting (CC)
3. Setup (SU)
4. Home (HO)
5. Basahin (BA)
6. Alalay Chatbot (CH)
7. Mga Alaala (MA)
8. Paalala (PA)
9. Sanayin (SA)
10. Settings and Researcher (SE, RE)
11. Non-functional (NF)
12. Non-goals (things that must NOT be built)

## 1. Sprint / phase plan (PRD §9)

| Phase | Delivers | Requirements | Exit gate |
|---|---|---|---|
| 1 | MVC skeleton, database, Setup | SU-01–SU-08, CC-06 | A senior completes Setup on a test phone |
| 2 | Basahin offline, Mga Alaala | BA-01–BA-05, BA-07–BA-10, MA-01, MA-02 | Bills and medicine boxes are read aloud in airplane mode |
| 3 | Chatbot and AI layer | CH-01–CH-12, BA-06, CC-03–CC-05 | Scripted commands run end to end online; guarded phrases are all refused |
| 4 | Paalala and Sanayin | PA-01–PA-09, SA-01–SA-09 | Reminders fire on every respondent phone model; practice sessions are logged |
| 5 | Offline fallback, accessibility, integration testing | CC-07, CH-12, NF-01–NF-08, RE-01–RE-03 | All offline functions pass; the 100-command test produces a results file |
| 6 | Pilot release and home use | All Must requirements | Respondents install, consent and complete one practice session |
| 7 | Evaluation | §6 success metrics | Logs exported, SUS collected, Lookout comparison done |

**Not assigned to a sprint:** CC-01, CC-02, HO-01, HO-02, SE-01, SE-02, NF-09–NF-15, BA-11, CH-13.
Check CC-01, CC-02, CC-06, NF-09, NF-10, NF-11, NF-13 and NF-14 **in every phase**, because
every phase adds spoken output, data and code. Check HO-xx and SE-xx in the phase that builds
or changes those screens. BA-11 and CH-13 wait for the needs assessment; report them as
"Deferred (needs assessment)".

## 2. Cross-cutting (all modules)

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| CC-01 | Nothing is sound-only | Every spoken output also shows as a caption at the calibrated size and triggers a vibration pattern | Must |
| CC-02 | Respectful short replies | Every reply uses "po" and has at most three sentences; a "Mas mabagal" button replays it slower | Must |
| CC-03 | Confirm before saving | No row is written to memories or reminders, edited or deleted until the senior answers "Oo" to a repeat-back | Must |
| CC-04 | Never guess | If no record or text matches, the reply is "Wala pa po akong naitalang tungkol diyan"; no invented answer appears in any test | Must |
| CC-05 | No medical advice | Dose, diagnosis and medicine-recommendation questions get a kind refusal and a referral, both online and offline, in 100% of guarded test phrases | Must |
| CC-06 | Private by default | No audio file is created; no photo leaves the phone; only the transcript or OCR text needed for the answer is sent to the AI | Must |
| CC-07 | Core works offline | With airplane mode on, reading aloud, core saving and recall phrases, reminders and practice all work | Must |

## 3. Setup

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| SU-01 | Language choice | Filipino or English can be selected; Filipino is the default | Must |
| SU-02 | Reading check sets text size | The senior picks the smallest line they can read; captions everywhere use that size | Must |
| SU-03 | Listening check sets volume, speed, pitch | The chosen values are saved and used by every spoken reply | Must |
| SU-04 | Medicine names and times | A helper enters names and times; there is no dose field anywhere in the app | Must |
| SU-05 | Practice time and family number | Both are saved; the family number powers the urgent-call button | Must |
| SU-06 | Consent | Setup cannot finish until consent is accepted; consent date and form version are stored | Must |
| SU-07 | Permissions with spoken reasons | Camera, microphone, notifications, exact alarms, full-screen alerts and battery exemption are each requested with a Filipino explanation; a denied permission shows how to fix it | Must |
| SU-08 | Voice and speech pack check | Setup reports whether a Filipino TTS voice and the offline Filipino speech pack are installed | Should |

## 4. Home

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| HO-01 | Two main actions | "Ano ito?" opens Basahin and "Magsalita" opens the chatbot, each reachable in one tap | Must |
| HO-02 | Today at a glance | Home shows the next reminder and whether today's practice is done | Must |

## 5. Basahin (reading)

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| BA-01 | Spoken camera guidance | The app says "Ilapit pa po nang kaunti" when text is too small and turns on the light when the image is too dark | Should |
| BA-02 | Capture by button or voice | A large button or the word "Basahin" captures the photo | Must |
| BA-03 | On-device OCR | Text is recognized without internet and ordered top to bottom; the temporary image is deleted after recognition | Must |
| BA-04 | Large captions with highlighting | Text shows at the calibrated size; the word being read is highlighted (sentence-level highlighting is an acceptable fallback) | Must |
| BA-05 | Read-aloud controls | "Ulitin", "Mas mabagal" and "Tigil" work while reading | Must |
| BA-06 | Ask about the document | Online, answers come only from the scanned text and the quoted line exists in it; offline, amounts and dates are found by rules or the whole text is read | Must |
| BA-07 | Date detection to reminder | Dates in numeric, English and Filipino formats are found; for a future date the app offers a reminder and "Oo" creates it | Must |
| BA-08 | Save the document | "I-save ito" stores a short summary as a document memory that the chatbot can recall | Must |
| BA-09 | Medicine labels | Dose questions are answered only with the label's own words plus a referral; no dose is computed | Must |
| BA-10 | Gallery screenshots | A text-message screenshot from the gallery can be read like a photo | Should |
| BA-11 | Scam check | Messages asking for a PIN or OTP, with unknown links or prize claims are flagged before reading | Could (needs assessment) |

## 6. Alalay Chatbot (Tandaan and Itanong)

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| CH-01 | Push-to-talk | One tap starts listening; listening stops after a short silence | Must |
| CH-02 | Show what was heard | "Narinig ko po: ..." appears before the app acts, so the senior can correct it | Must |
| CH-03 | Save by category | Item location, home check, medicine log, conversation note and personal info are each saved under the right category after a repeat-back | Must |
| CH-04 | Recall with time | "Nasaan ang salamin ko?" returns the latest matching record with its time; records older than 3 days add "Medyo matagal na po ito" | Must |
| CH-05 | Synonyms | salamin, antipara and eyeglasses find the same record | Must |
| CH-06 | Follow-ups | "Eh yung susi?" works after a recall question (online) | Should |
| CH-07 | Set reminders by voice | "Paalalahanan mo ako bukas ng alas tres" creates a reminder after confirming the date and time | Must |
| CH-08 | Edit and delete by voice | "Mali, nasa mesa pala" and "Burahin mo yung tungkol sa susi" change or remove the record after confirming | Must |
| CH-09 | Medicine log closes reminder | "Nakainom na ako" saves a medicine log and closes the pending medicine reminder | Must |
| CH-10 | Everyday questions | Online, simple questions get a short answer with "po"; offline the app says internet is needed | Should |
| CH-11 | Urgent words | "Masakit ang dibdib ko" or "Nahihilo ako" shows large "Tawagan ang pamilya" and "911" buttons within 1 second, online or offline; the app never dials by itself | Must |
| CH-12 | Offline core phrases | "Tandaan mo ...", "nasa ...", "Nasaan ...?", "Nakainom na ba ...?", "naka-lock" and "napatay" work in airplane mode | Must |
| CH-13 | Pakinggan caption mode | The other person's speech appears as large captions and "I-save ito" stores it as a conversation note | Could (group decision) |

## 7. Mga Alaala (saved memories)

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| MA-01 | Browse by category | Saved memories are grouped by category, newest first, in large text | Must |
| MA-02 | Edit and delete | Each memory can be edited or deleted after a confirmation | Must |

## 8. Paalala (confirm-only reminders)

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| PA-01 | Exact-time alert with the app closed | The reminder fires within 1 minute of its time with the phone idle and the app closed, on phones where exact alarms are allowed | Must |
| PA-02 | Multimodal alert | Full-screen alert with spoken question, caption, screen flash and a vibration pattern per type (medicine and appointment differ) | Must |
| PA-03 | Fallback alert | If full-screen alerts are not allowed, a high-priority notification with sound and vibration opens the Paalala screen | Must |
| PA-04 | Answers | "Oo", "Hindi pa" and "Mamaya na" work by tap or voice; each answer is logged with its time | Must |
| PA-05 | Repeat and missed | "Mamaya na" or no answer repeats after 10 minutes, up to three times, then the reminder is logged as missed | Must |
| PA-06 | Answers become records | "Oo" to a medicine reminder writes a medicine log, so "Nakainom na ba ako?" answers correctly | Must |
| PA-07 | Date reminder timing | Date reminders fire the evening before and the morning of the date; the senior can change this | Should |
| PA-08 | Survives reboot | Pending reminders are rescheduled after a restart or a clock or time-zone change | Must |
| PA-09 | No dose in reminders | Reminder text never states or changes a dose | Must |

## 9. Sanayin (recall practice)

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| SA-01 | Daily invitation | At the practice time the app asks "Magsanay po tayo sandali?"; "Mamaya na lang" postpones it | Must |
| SA-02 | Up to three due items | Each session asks at most three due items, lowest box first | Must |
| SA-03 | Template questions only | Every question comes from a fixed template filled with a saved memory; no AI is used and it works offline | Must |
| SA-04 | Category rules | Personal info follows the full schedule; upcoming dates until the date passes; conversation notes for 7 days; item locations use only the latest location and retire after 3 days or a new save; home checks and medicine logs are never practiced | Must |
| SA-05 | Leitner schedule | A correct answer moves the item up one box (1, 2, 4, 7, 14 days); a wrong answer or "Hindi ko po maalala" returns it to Box 1 | Must |
| SA-06 | Forgiving answer check | Answers are normalized and fuzzy-matched against key words, so small mishearings still count | Must |
| SA-07 | Kind feedback | Correct: "Tama po! Magaling." Wrong: "Ayos lang po. Ang itinala ninyo: ..." No scores are shown | Must |
| SA-08 | Retest a miss | A missed item is asked once more at the end of the same session | Must |
| SA-09 | Logging | Every answer is logged with date, box and result | Must |

## 10. Settings and Researcher screen

| ID | Requirement | Acceptance criteria | Priority |
|---|---|---|---|
| SE-01 | Adjust comfort settings | Text size, voice speed, pitch, vibration and practice time can be changed at any time | Must |
| SE-02 | Delete everything | "Burahin lahat" removes all data after two confirmations | Must |
| RE-01 | Hidden researcher screen | Opens only through a hidden gesture; sets the participant code and test mode | Must |
| RE-02 | CSV export | Exports reminder responses, practice logs and AI interaction logs, keyed by participant code with no names | Must |
| RE-03 | Scripted command test | Runs the scripted Filipino, English and Taglish commands and saves intent and entity results | Must |

## 11. Non-functional (proposed targets; confirm with adviser)

| ID | Area | Requirement | Proposed target |
|---|---|---|---|
| NF-01 | Responsiveness (offline) | End of speech to start of spoken reply, using rules | 2 s or less |
| NF-02 | Responsiveness (online) | End of speech to reply when the AI is used | 5 s typical; at 8 s the app falls back to rules |
| NF-03 | OCR speed | Capture to captions on a mid-range phone | 3 s or less |
| NF-04 | Reminder accuracy | Delay between scheduled time and alert | Within 1 minute where exact alarms are allowed |
| NF-05 | Readability | Caption text contrast against background | At least 7:1 (WCAG AAA) |
| NF-06 | Touch targets | Height of main action buttons | At least 64 dp |
| NF-07 | Text scaling | Captions at the largest calibrated size | No clipped or overflowing text on any screen |
| NF-08 | Offline coverage | Core functions usable in airplane mode | All rows marked "Works" in the concept's online/offline table |
| NF-09 | Privacy | Where personal data is stored | Only on the phone, in an encrypted SQLite database; no audio stored |
| NF-10 | Data minimization | What is sent to the AI | Only the transcript and last three turns, OCR text, or retrieved records |
| NF-11 | Reliability | Data safety when the app is closed or killed | No saved memory or log is lost; writes use transactions |
| NF-12 | Compatibility | Supported phones | Android; minimum version set after the needs assessment lists respondents' phones |
| NF-13 | Language | Interface and replies | Filipino by default with "po"; English available |
| NF-14 | Maintainability | Code structure | Strict MVC; zero `flutter analyze` issues; unit tests for all parsing and scheduling rules |
| NF-15 | Cost | AI usage during the pilot | Under US$10 total, with a daily request cap and a budget alert |

## 12. Non-goals (flag any code that drifts into these)

- Improving memory capacity or treating memory loss. The study does not measure cognitive change.
- Medical advice: interpreting doses, diagnosing or recommending medicine.
- Sharing data with family members, or syncing to the cloud.
- Reading handwriting, including handwritten prescriptions.
- Out of scope: iOS build, accounts and login, web dashboard, Family Summary, caregiver sharing,
  cloud backup, dose logic, interaction checks, AI-generated practice questions, real-time
  cloud voice, and fine-tuned models.
