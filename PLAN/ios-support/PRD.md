# iOS support (iPhone and iPad): PRD

| | |
|---|---|
| **Status** | Approved (2026-12-14: the user approved the plan in session, which this project treats as PRD and AC approval) |
| **Tier** | L (new platform, native project, cross-module wiring) |
| **PRD IDs** | NF-12 (extended), SU-07, SU-08, PA-01–PA-03, BA-03, CH-01, CC-01, NF-07, NF-09 |
| **Sprint / phase** | — |
| **Code name** | `ios-support` |
| **Last updated** | 2026-12-14 |

## Overview
AlalAi runs on iPhone and iPad with the same features as on Android: Lai, Basahin, Paalala,
Sanayin, Library and Pamilya. The Android app keeps working as before.

## Problem
The app only targeted Android: there was no `ios/` project, and several services treated every
non-Android platform as "web": permissions read as granted without asking, alarms never asked
for iOS sound or Focus breakthrough, and TTS could never find a voice.

## Goals
- The app builds and runs on iOS 15+ iPhones and iPads (NF-12, extended).
- Setup asks iOS for each permission with its spoken reason and shows only the rows iOS has (SU-07).
- Reminders ring on iOS within iOS's 64-notification limit (PA-01–PA-03).
- Speech, voice and OCR behave as on Android where iOS allows it (CH-01, SU-08, BA-03).
- Data stays on the phone: the key and PIN never sync or back up; the DB file is excluded from backups (NF-09).

## Functional requirements
| ID | Summary | Priority |
|---|---|---|
| NF-12 | Android and (ASSUMPTION) iOS 15+ | Must |
| SU-07 | iOS: camera, microphone (+ speech recognition), notifications, each with a spoken reason | Must |
| SU-08 | Voice and speech check works on iOS (no Android-only `isLanguageInstalled`) | Should |
| PA-01–PA-03 | Time-sensitive local notifications; soonest 60 kept under iOS's 64 cap | Must |
| BA-03 | ML Kit Latin OCR on iOS (resource bundle shipped) | Must |
| NF-07 | No overflow at 2.2× on iPad widths (centred phone-wide column) | Must |
| FR-1 | ASSUMPTION: same bundle id as Android, `com.alalayai.alalay`; display name AlalAi | Must |
| FR-2 | Time Sensitive + Increased Memory Limit entitlements. The ASSUMPTION of a paid Apple Developer Program was wrong (user, 2026-12-22: no membership), so they may be impossible to check on a device | Must |

## Scope
**In:** `ios/` project, Info.plist usage strings (Filipino), entitlements, Podfile, ML Kit bundle
script, app icons, service-level platform branches, iPad column, macOS CI build, docs.
**Out:** App Store listing, screenshots, TestFlight setup, Firebase/App Check, iOS widgets, Apple
Watch, critical alerts (need Apple approval), a native iOS Filipino TTS voice (Apple has none).

## Dependencies and constraints
No new packages: every dependency already ships an iOS implementation. Minimum iOS 15.0 is set
by `google_mlkit_text_recognition` and `flutter_edge_ai`. Lock scope, no-dose and privacy rules
in CLAUDE.md apply unchanged.

## Assumptions
- ASSUMPTION: iOS 15+ is the supported range (NF-12 says "Android"; extended here).
- ASSUMPTION: Filipino speech recognition and a Filipino voice may be missing on iOS; Setup's SU-08 check reports it rather than the app working around it.

## Open questions
1. Is Filipino (`fil-PH`) in `SFSpeechRecognizer.supportedLocales()` on the test iPhones? Owner: user, on device. Blocks: nothing in code; affects CH-01 on iOS.
