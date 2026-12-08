# Lai photo (+): acceptance criteria

| | |
|---|---|
| **Status** | Approved (2026-12-09, with the "Lai page redesign" plan) |
| **Last updated** | 2026-12-09 |

## Requirement checks
| ID | Check | Evidence | Done |
|---|---|---|---|
| FR-1 | Tapping + shows both options at 2.2× text with no overflow | Widget test | ☑ `lai_screen_test` (+ takes a photo) |
| FR-2 | Basahin for-Lai mode pops with the document and does not read it aloud; the image is deleted | Widget test (fake camera, OCR) | ☑ `lai_screen_test` (+ takes a photo; closed picker) |
| FR-3 | Attach → "Nagpadala ng larawan" + a rules summary (online and offline; changed 2026-12-09) | Controller test | ☑ `lai_controller_test` (attach) |
| FR-4 | A scam text gets `scamWarning` first | Controller test | ☑ `lai_controller_test` (scam) |
| FR-5 | Offline rules answer; online quoted answer; not found → Basahin offer; a saved memory still answers recall | Controller test | ☑ `lai_controller_test` (offline, online, not found) |
| FR-6 | "Buksan sa Basahin" pushes Basahin showing the document | Widget test | ☑ `lai_screen_test` (Buksan sa Basahin) |
| FR-7 | The DB holds no document text; Bagong usapan clears the photo | Controller test | ☑ `lai_controller_test` (never stored; Bagong usapan) |
| FR-8 | Replies go through `say` (caption + vibration) | Controller test (fake TTS/feedback) | ☑ `lai_controller_test` (spoken via `say`) |

## Phone check (user)
1. Lai page → + → Kumuha ng litrato → take a photo of a bill. Lai says the amount and due date.
2. Ask "Magkano?" online: the answer is from the bill.
3. Tap "Buksan sa Basahin": the full text is read with highlighting.
4. + → Pumili ng larawan → a scam-looking text screenshot: Lai warns first.
5. Airplane mode: + → photo → offline summary; a question offers Basahin.
6. Bagong usapan, then ask about the photo: Lai no longer knows it.

## Tests
- [x] Controller: attach summary online/offline, scam first, question online/offline, cleared by new chat, nothing stored
- [x] Widget: + sheet; Buksan sa Basahin; Basahin for-Lai mode pops
- [x] Architecture test
