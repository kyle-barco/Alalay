# 2026-12-05 · Gemini adapter owns name masking, the online switch and the quote check

Tier S (refactor and bug fix; no new PRD requirement, no schema change).
Status: **Done**. A phone check is still pending.

## Why
An architecture review found the following problems:
- Lai and Basahin each built their own `NameMask`, checked `onlineAi`, and unmasked replies. Every new Gemini caller had to remember privacy rule 2.
- Basahin's check against invented quotes accepted any quote containing a short OCR line ("P").
- Lai's "Offline na sagot" tag was set as a side effect inside `_onPhoneAnswer`.

## Change
- `GeminiAiService` takes `names` and `enabled` callbacks:
  - It masks every input: transcript, history, OCR text, question and turns.
  - It restores names in every output: intent fields, the everyday reply, and the document answer and quote.
  - When `enabled()` is false it sends nothing and sets `lastFailure = offline`.
- `main.dart` passes only the `GeminiClient`. `app.dart` builds `GeminiAiService` after `SettingsController` with live settings. The second `AiInteractionRepository` in `main.dart` is gone.
- Lai and Basahin pass raw text. Lai still reads `onlineAi` to decide its reply and tag.
- `DocumentRules.quotesDocument(quote, doc)` passes a quote when 70% or more of its words appear in one OCR line or two neighbouring lines. It checks quote → document only.
- Lai's `_lai(..., fallback:)` tags on-phone answers explicitly.
- Kept on purpose:
  - Basahin's fallback order: rules, then Gemini, then read aloud.
  - Basahin does not use the on-phone model.
  - Basahin's failure reply is unchanged.
  - `AiService.lastFailure` stays.

## Tests
- `gemini_service_test.dart`: masking for intent, document and everyday calls; the switch-off case.
- `document_rules_test.dart`: `quotesDocument` cases.
- `basahin_controller_test.dart`:
  - the duplicated BA-06 pair is removed
  - the AI test now uses a question the rules cannot answer
  - a one-letter-line test
- `lai_controller_test.dart`: the masking test is removed (now covered at the adapter).
- `test/app_test.dart`: the real `app.dart` wiring sends masked names and stops sending once online AI is switched off. `FakeGeminiClient` moved to `test/helpers/fakes.dart`.

## Follow-up (not in this change)
- A quote with a wrong number still passes `quotesDocument`. Both `"P 1,350.00"` and `"Due Date: Dec 30, 2026"` match the bill, because fuzzy word matching ignores the digits that differ. The old check had the same weakness. Basahin speaks the AI's quote, so a wrong amount or date could be read out. Fix: speak the matched document line instead of the AI's text, or match number tokens exactly.

## Phone check (pending)
- Lai online: a question with a saved name gets a reply with the real name.
- AI switch off: the rules answer.
- Offline with the on-phone model: the reply is tagged "Offline na sagot".
- Basahin: an AI answer to a bill question.
