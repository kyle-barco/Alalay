# Lai photo (+): AI handoff

| | |
|---|---|
| **Feature status** | Built, check pending |
| **Current phase** | Acceptance check, phone check |
| **Last session** | 2026-12-09 |

## Context
A + button on the Lai page takes or picks a photo through Basahin, and Lai summarises it in the chat. See [PRD.md](PRD.md) and [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md). Approved with the 2026-12-09 "Lai page redesign" plan (Part B).

## Read before coding
- [CLAUDE.md](../../CLAUDE.md), [lai-sessions/AI_HANDOFF.md](../lai-sessions/AI_HANDOFF.md)
- Skills: `alalay-mvc`, `alalay-safety-and-voice`

## Progress
- **Waiting on the user:** FR-3 and FR-5 were built differently from the approved plan (see the PRD rows marked changed 2026-12-09). The user needs to confirm.
- **Done:** Phases 1–4 (see the deviations in [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md)). Full suite 646 passing, analyze clean. Nothing is committed yet.
- **Remaining:** `alalay-acceptance-check`, then the phone check in [ACCEPTANCE_CRITERIA.md](ACCEPTANCE_CRITERIA.md).

## Next recommended action
Phone check with `flutter run --dart-define-from-file=secrets.json`: + → camera on a bill, then + → gallery on a text screenshot (gallery right after camera), a question online and in airplane mode, Buksan sa Basahin, Bagong usapan.

## Decisions
- The scam check is `ScamDetector` (as in Basahin), not `SafetyRules`.
- The document text is never stored; the chat entry is only "Nagpadala ng larawan".
- Basahin's for-Lai mode hands the document back before `showDocument`, so nothing is read aloud twice.
- The summary uses the offline rules even online (only the photo's own lines; no unchecked AI text).
- `BasahinController.captionLogged` is false: what Basahin says (document lines) is never saved as an Abiso notice in Lai's chat.
