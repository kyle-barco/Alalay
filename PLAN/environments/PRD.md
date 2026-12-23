# Environments (DEV / STAGING / PROD): PRD

| | |
|---|---|
| **Status** | Draft |
| **Tier** | L |
| **PRD IDs** | NF-09, NF-10, NF-11, NF-12. The PRD has no requirement for environments, so the rest are FR-1–FR-10 below |
| **Sprint / phase** | Before phase 6 (pilot release) |
| **Code name** | `environments` |
| **Last updated** | 2026-12-23 |

## Overview
Three separate builds of AlalAi: DEV for daily work, STAGING for release candidates, PROD for seniors.
They install side by side and cannot reach each other's data, keys or quota.

## Problem
- Every build has the same app ID, version code and Gemini key. A developer's test build can replace a
  senior's app and run an unfinished migration on their data.
- Release builds use the debug key of whichever laptop made them. An APK from another laptop will not
  install until the app is uninstalled, and uninstalling erases the data.
- There is no server copy. What is lost on a phone is lost for good.

**There is no production yet** (confirmed 2026-12-23: only team phones have the app). App IDs and the
signing key can still be chosen freely; after the first senior installs it, they cannot change.

## Goals
- No DEV or STAGING build can touch a PROD install, its data or its Gemini quota.
- Nothing reaches seniors without a passed STAGING check and a named person's approval.
- An update never loses data (NF-11).

## Users
Developers, QA testers, the two release approvers. Seniors only see a normal app.

## Functional requirements

| ID | Requirement | Priority |
|---|---|---|
| FR-1 | DEV, STAGING and PROD install side by side on one phone, with different names and icons | Must |
| FR-2 | A build whose settings file belongs to another environment fails | Must |
| FR-3 | The app refuses to start when its environment settings do not match, or when DEV/STAGING holds the PROD key | Must |
| FR-4 | STAGING and PROD release builds fail without their own signing key; no fallback to the debug key | Must |
| FR-5 | The PROD Gemini key and signing key are readable only by an approved run on a `v*` tag | Must |
| FR-6 | A PROD release needs a STAGING build of the same commit and a person's approval | Must |
| FR-7 | Version codes always increase, and Settings shows the version, build number and environment | Must |
| FR-8 | A secure-storage read error never deletes data | Must |
| FR-9 | An older app refuses a newer database and leaves it unchanged | Must |
| FR-10 | The encrypted database is copied before a migration, and the copy is deleted after 14 days or with "Burahin lahat" | Should. **ASSUMPTION**, see open question 1 |

## Non-functional requirements
NF-09 and NF-10 (no new personal data leaves the phone) and NF-11 (no saved memory is lost).

## Scope
**In:** Android flavors, iOS schemes, startup and build checks, CI delivery through Firebase App
Distribution, release approval, recovery steps.

**Out:** any server or cloud database, remote feature flags, a data export feature, Play Store and App
Store listings, moving Gemini to Firebase AI Logic (its own feature, needed before a public release).

## Dependencies and constraints
- No new Dart packages. `appFlavor`, `appBuildName` and `appBuildNumber` are in the Flutter SDK.
- App Distribution only delivers APKs. No Firebase SDK goes into the app.
- The workflow files say the repository is public. **An APK with a key must never be a GitHub artifact
  or release file.**
- iOS: no Mac and no paid Apple membership, so only simulator builds and a borrowed iPhone.
- GitHub's free plan gives required reviewers and environment secrets to public repositories only.
- Never rename `alalay.db`, `alalay_db_key_v1`, `alalai_lock_pin_v1` or the Kotlin namespace.

## Open questions
1. **Pre-migration copy (blocks FR-10).** A memory the senior deletes would stay in the encrypted copy
   for up to 14 days. Accept? Recommended: yes.
2. **Release approvers and keystore holders (blocks Phase 4).** Which two people?
3. **Pilot size (blocks Phase 5).** Google plans to require registered developers worldwide in 2027.
   A free limited account covers 20 devices; more needs full verification.
4. **Crash reporting.** Crashlytics needs a new package, Firebase in the app and new consent text.
   Recommended: not in PROD until the adviser agrees.
5. **Repository visibility (blocks Phase 3).** The workflows say public, `.github/ai-review/README.md`
   says private.
6. **Gemini model.** `AppConfig.geminiModel` is `gemini-3.5-flash-lite`, but its comment records a check
   of `gemini-3.1-flash-lite`. Which one is intended?
