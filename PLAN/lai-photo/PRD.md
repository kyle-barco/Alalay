# Lai photo (+): PRD

| | |
|---|---|
| **Status** | Approved (2026-12-09, with the "Lai page redesign" plan, Part B) |
| **Tier** | M (no schema change) |
| **PRD IDs** | BA-02, BA-03, BA-06, BA-09, BA-10, BA-11, CC-01, CC-03, CH-10, NF-09. New behaviour is FR-n and marked ASSUMPTION. |
| **Sprint / phase** | Unassigned (user request, 2026-12-09) |
| **Code name** | `lai-photo` (`BasahinRequest`, `LaiController.attachDocument`) |
| **Last updated** | 2026-12-09 |

## Overview
A **+** button sits on the left of Lai's input box, outside it (like Messenger). It offers **"Kumuha ng litrato"** (camera) and **"Pumili ng larawan"** (gallery). Both use Basahin's own camera and on-phone reading. The text comes back to Lai, who gives a short summary in the chat and answers questions about it. A **"Buksan sa Basahin"** button opens the full text with Basahin's reading tools.

## Problem
To ask Lai about a paper (a bill, a letter, a text message), the senior must leave the chat, open Basahin, and ask there. The user asked for the photo to go straight into the chat (2026-12-09): "Camera and upload a photo. The camera is same with the basahin feature."

## Users and stories
- As a senior, I tap +, take a photo of my electric bill, and Lai tells me the amount and due date in the chat. (FR-1, FR-3)
- As a senior, I pick a screenshot of a text message, and Lai warns me first if it looks like a scam. (FR-2, FR-4)
- As a senior, I ask "Kailan ang bayad?" about the photo and get an answer from the paper itself. (FR-5)
- As a senior, I tap "Buksan sa Basahin" to hear the whole paper read with highlighting. (FR-6)

## Requirements
| ID | Requirement | Priority |
|---|---|---|
| FR-1 | The + button (64 dp, left of the input box) opens a sheet with "Kumuha ng litrato" and "Pumili ng larawan". ASSUMPTION | Must (user) |
| FR-2 | Both options open Basahin in a for-Lai mode (camera with spoken guidance, or the gallery picker). After reading, Basahin closes and hands the text back to Lai instead of reading it aloud. The photo is deleted right after reading (BA-03, NF-09). | Must (user) |
| FR-3 | Lai adds "Nagpadala ng larawan" as the senior's chat entry and answers with a 1–3 sentence summary from `DocumentRules.summarize`, online and offline (**changed 2026-12-09**: the approved plan used Gemini online; the rules use only the photo's own lines, so no unchecked AI text). A medicine label gets a short "label ng gamot" reply and a referral instead. It ends with an invitation to ask. | Must |
| FR-4 | A document that `ScamDetector` flags gets the scam warning first, before any summary (BA-11). | Must |
| FR-5 | While a photo is open in the chat, questions are answered only with the photo's own lines: the offline rules first (amounts, dates), then Gemini online with the quote check (BA-06). When neither finds it, Lai says so and offers "Buksan sa Basahin" (**changed 2026-12-09**: the plan said offline would only say internet is needed). Recall questions check saved memories first (CH-04). Medicine labels keep BA-09: label words and a referral, no dose. | Must |
| FR-6 | Lai's summary bubble has a "Buksan sa Basahin" button that shows the same document in Basahin with the usual read-aloud, save and reminder offers. Saving and reminders stay confirm-first there (CC-03). | Must |
| FR-7 | The document text is kept in memory only. It is not written to `chat_messages` (replies that quote it are shown but not saved) or to memories unless the senior saves it in Basahin, and is cleared by "Bagong usapan", opening another chat, or a quiet-spell rollover. Exception: researcher test mode (`AppSettings.testMode`, off by default, not built yet) lets `ai_interactions` store AI text, as for Basahin. ASSUMPTION | Must (privacy) |
| FR-8 | Everything Lai says here is captioned and vibrates like any Lai reply (CC-01). | Must |

## Non-goals
- No image is sent to Gemini; only the recognized text (masked).
- No photo or thumbnail is kept or shown in the chat.
- No new camera code or packages.
- No question answering about a photo after the chat is closed or the app restarts (the text is gone by design).

## Constraints
- MVC: Basahin's controller does capture and OCR; `LaiController` handles the chat side. Views only pass the `ScannedDocument` along.
- Strings in `StringsFil` / `ReplyTemplates`; tokens in `AlalayTheme`.
- Basahin's normal mode must not change.

## Open questions
None.
