# Security Hardening & Countermeasure Gaps: PRD

| | |
|---|---|
| **Status** | Approved |
| **Tier** | M |
| **PRD IDs** | CC-06, NF-09, NF-10, SE-02 |
| **Sprint / phase** | Cross-cutting (Security Hardening) |
| **Code name** | `security-audit` |
| **Last updated** | 2026-12-08 |

## Overview
Addresses the 3 unprotected and 7 partially protected security risks identified in [SECURITY_AUDIT.md](SECURITY_AUDIT.md). Ensures shared-phone locks cover all intended screens and destructive actions, hardens PIN storage and brute-force resistance, prevents log/PII leakage, and configures proper Android release signing and shrinking.

## Problem
While Alalay's core encryption (SQLCipher + Android Keystore), safety rules, and OCR media cleanup are strong, several gaps remain: `PamilyaScreen` is not gated by `LockGate`, 4-digit PINs have no brute-force throttling and are stored unhashed, `AppLogger` prints raw warning strings to `logcat` in release builds, and Android release builds use the debug signing key without R8 shrinking.

## Goals
- Enforce shared-phone PIN/biometric lock on `PamilyaScreen` and destructive Profile/Settings actions (CC-06).
- Protect 4-digit PINs against brute-force guessing and plaintext Keystore reads.
- Ensure `"Burahin lahat"` leaves no recoverable SQLite pages on disk (SE-02).
- Prevent PII/exception leakage to `logcat` in release builds and extend PII redaction before Gemini calls (NF-09, NF-10).
- Enforce HTTPS and file-size checks on offline model downloads, and harden Android release build configuration.

## Users
- Filipino senior (primary) — protected from unauthorized access on shared phones and accidental/malicious data erasure.
- Developer / Researcher — able to build properly signed, shrunk release APKs and audit dependencies.

## Functional requirements
| ID | Summary | Priority |
|---|---|---|
| FR-1 | `ASSUMPTION:` Gate `PamilyaScreen` with `LockGate` when `Settings.needsLock` is true, and auto-relock on leave/background (RISK-01). | Must |
| FR-2 | `ASSUMPTION:` Add PIN attempt tracking and exponential backoff / temporary lockout in `LockService` after consecutive failed attempts (RISK-02). | Must |
| FR-3 | `ASSUMPTION:` Store a salted hash of the 4-digit PIN in `FlutterSecureStorage` instead of plaintext, with backward-compatible migration for existing installs (RISK-03). | Should |
| FR-4 | `ASSUMPTION:` Require PIN/biometric confirmation before `"Burahin lahat"` and `saveFamilyPhone` when `needsLock` is true, and guard `/memory-edit` (RISK-04). | Should |
| FR-5 | `ASSUMPTION:` Run `VACUUM` or delete/re-key `alalay.db` during `wipeAll()` (RISK-07). | Should |
| FR-6 | `ASSUMPTION:` Suppress `AppLogger` `debugPrint` in release builds and sanitize `warn()` messages (RISK-09). | Must |
| FR-7 | `ASSUMPTION:` Redact phone numbers, emails, and ID-like digit sequences in `NameMask` / pre-Gemini filter (RISK-10). | Could |
| FR-8 | `ASSUMPTION:` Enforce `https://` scheme and `localModelBytes` size check in `EdgeAiLocalLlmService.download()` (RISK-15). | Should |
| FR-9 | `ASSUMPTION:` Configure `android/key.properties` release signing and enable `isMinifyEnabled = true` / `isShrinkResources = true` in `android/app/build.gradle.kts` (RISK-18). | Must |

## Scope
**In:** Countermeasures for RISK-01, RISK-02, RISK-03, RISK-04, RISK-07, RISK-09, RISK-10, RISK-15, RISK-18, plus dependency verification (RISK-16).  
**Out:** Migration from developer Gemini API key to Firebase AI Logic + App Check / backend proxy (RISK-14) — tracked as a separate pre-public-release milestone per [CLAUDE.md](../../CLAUDE.md#L380) because it requires Firebase/server setup.

## Dependencies and constraints
- Must preserve `CLAUDE.md` rule: **Home, Lai, and reminders must never be locked**.
- Must pass `test/architecture/mvc_imports_test.dart` (strict MVC layer rules).
- No new packages unless justified (`crypto` is already in `pubspec.yaml` for PIN hashing).

## Assumptions
- `ASSUMPTION:` Existing `alalai_lock_pin_v1` plaintext PINs on test devices should be migrated seamlessly on first `checkPin` or cleared cleanly.
- `ASSUMPTION:` Lockout cooldown on `LockGate` should not block the senior from accessing Home, Lai, or Paalala reminders.

## Open questions
1. **Owner: Maintainer** — Should `LockService` share a single unlock session across `Library` and `Pamilya`, or should each tab require its own unlock?
2. **Owner: Maintainer** — What lockout duration/threshold is appropriate for seniors who accidentally mistype their PIN (e.g., 5 attempts → 30-second cooldown, or progressive)?
3. **Owner: Maintainer** — Is a release keystore (`android/key.properties`) already provisioned for release builds, or should `build.gradle.kts` fall back to debug only when `key.properties` is absent?
