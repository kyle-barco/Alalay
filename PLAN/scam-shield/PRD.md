# Scam & Fraud Shield (BA-11): PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | M |
| **PRD IDs** | BA-11, CC-01, CC-02, CC-06, CC-07 |
| **Sprint / phase** | Unassigned (Could — needs assessment) |
| **Code name** | `scam-shield` (inside `basahin`) |
| **Last updated** | 2026-12-02 |

## Overview
Scam & Fraud Shield extends **Basahin** (`/basahin`, `BasahinController`) to check recognized OCR text (from camera capture or gallery screenshots per BA-10) for common scam indicators—messages asking for a PIN or OTP, unknown links, or prize claims—and flag them **before** reading the message aloud.

## Problem
Seniors using Basahin to read SMS screenshots or printed messages may encounter phishing, OTP/PIN theft, or prize-claim scams. Without a pre-reading warning, Basahin reads the message aloud immediately, which could lead the senior to act on a fraudulent request.

## Goals
- Flag messages containing PIN/OTP requests, unknown links, or prize claims before Basahin reads them aloud (BA-11).
- Deliver the warning accessibly with caption, spoken Filipino reply with "po", and vibration (CC-01, CC-02).
- Run the check completely offline on-device without sending photos or extra data to the cloud (CC-06, CC-07).

## Users
- **Senior (primary):** Uses Basahin to scan a printed message or gallery screenshot and receives a clear warning before reading if scam indicators are detected.

## User stories
- As a senior, I want Alalay to warn me before reading a message that asks for my PIN or OTP, contains an unknown link, or claims I won a prize, so that I do not fall for a scam (BA-11).
- As a senior, I want the scam warning to be shown in large text, spoken aloud in respectful Filipino, and paired with vibration, so that I can notice and understand it even with poor vision or hearing (CC-01, CC-02).

## Functional requirements
| ID | Summary | Priority |
|---|---|---|
| BA-11 | Messages asking for a PIN or OTP, with unknown links or prize claims are flagged before reading | Could (needs assessment) |
| FR-1 | `ASSUMPTION:` On-device rule-based detector in `lib/services/nlp/` inspects `ScannedDocument` text for (a) PIN/OTP requests, (b) unknown/suspicious links, and (c) prize claims. | Could |
| FR-2 | `ASSUMPTION:` When flagged, `BasahinController.showDocument` pauses before `readAloud()`, sets a flagged state, and speaks a short Filipino warning (`ReplyTemplates`) with caption and vibration (`FeedbackPattern.error` or `confirm`). | Could |
| FR-3 | `ASSUMPTION:` The senior can choose to still read the message aloud ("Basahin pa rin") or cancel/scan again ("Huwag basahin" / "I-scan ulit"). | Could |

## Non-functional requirements
- **NF-01 / NF-07 / NF-06:** Offline rule check must be fast, warning UI must have ≥64 dp touch targets and not overflow at 2.2× text scale.
- **NF-09 / NF-10:** All scam detection runs locally on-device; no photo or text is sent to Gemini for scam checking.
- **NF-13 / NF-14:** Filipino by default with "po"; strict MVC with unit tests for all detection rules.

## Scope
**In:**
- Offline rule-based detection of PIN/OTP requests, unknown links, and prize claims on `ScannedDocument` in Basahin.
- Pre-reading warning state in `BasahinController` and warning UI in `BasahinScreen`.
- Spoken warning + caption + vibration (CC-01, CC-02).

**Out:**
- Cloud/AI-based scam classification or external URL reputation lookups (CC-06, CC-07).
- SMS/call interception outside Basahin.
- Reporting scams to family members or external authorities (PRD §12 non-goal: sharing data with family members / cloud sync).

## Dependencies and constraints
- Depends on existing `BasahinController` ([basahin_controller.dart](../../lib/controllers/basahin_controller.dart)), `ScannedDocument` ([scanned_document.dart](../../lib/models/scanned_document.dart)), `ReplyTemplates` ([reply_templates.dart](../../lib/utils/reply_templates.dart)), and `StringsFil` ([strings_fil.dart](../../lib/utils/strings_fil.dart)).
- Must follow `alalay-mvc` and `alalay-safety-and-voice` rules.

## Technical considerations
- Reuse `BasahinController.showDocument()` as the single entry point for both camera OCR and gallery screenshots (BA-10).
- Implement pure-Dart detection rules in `lib/services/nlp/` (e.g., `scam_detector.dart` or `ScamDetectorService`) following the pattern of `DocumentRules` and `SafetyRules`.

## Assumptions
- `ASSUMPTION:` **User choice after flag:** When a message is flagged, the senior is given an option to either still read it aloud or cancel/scan again, rather than permanently blocking the text.
- `ASSUMPTION:` **Detection scope:** Rule-based keyword/regex matching in Filipino, English, and Taglish for PIN/OTP, URLs/links, and prize claims is sufficient for BA-11 without an external blocklist or AI call.
- `ASSUMPTION:` **Warning copy:** Exact Filipino warning text in `ReplyTemplates` and button labels in `StringsFil` will be finalized upon approval.

## Open questions
1. **Owner: User/Adviser** — Should a flagged message allow the senior to proceed with reading aloud ("Basahin pa rin"), or should reading be blocked unless dismissed?
2. **Owner: User/Adviser** — Are there specific Filipino/Taglish scam phrases or trusted domains (e.g., official government/bank domains) from the needs assessment that must be included or excluded?
