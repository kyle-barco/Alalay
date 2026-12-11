# Plan: Create CLAUDE.md for Alalay
**Date**: 2026-11-25  (edited)
**Status**: Executed

## Context

No CLAUDE.md existed. Task: create a comprehensive, project-specific instruction file for Claude Code and other AI agents. Documentation-only — no source code changes.

## Key findings from codebase exploration

- **App**: Alalay — voice-first memory-support assistant for Filipino seniors. Local-only, no accounts, encrypted SQLCipher DB.
- **Stack**: Flutter 3.x / Dart 3.x, Provider, sqflite_sqlcipher, firebase_ai (Gemini), ML Kit OCR, flutter_tts, speech_to_text, local_auth. Android-only (minSdk 29). Firebase packages in pubspec but NOT wired (no google-services.json, no firebase_options.dart).
- **Architecture**: MVC + Repository layer. Services → Repositories → Controllers → Views. All controllers are ChangeNotifier. Provider for DI + state at root (app.dart).
- **Architecture test**: `test/architecture/mvc_imports_test.dart` enforces import layer rules at compile-time.
- **Sprint 2 stubs**: Lai, Features, Pamilya screens show ComingSoonScreen. No LaiController exists yet.
- **Known live issue**: `PinnedConfirm._AnswerButtons` is commented out (confirm_card.dart:44) — renders a question with no buttons if PinnedConfirm is used.
- **Critical design constraint**: Doses are NEVER stored (medicine/reminder/memory/controller all enforce this). Safety rule, not an oversight.
- **Privacy model**: DB key in Android Keystore; names masked `[PANGALAN]` before Gemini; photos deleted after OCR; no audio kept; Library/Pamilya optionally locked — Home/Lai/reminders NEVER locked.

## Files created

- `CLAUDE.md` — project root
- `PLAN/2026-11-25-create-claude-md.md` — this file

## Plan folder convention

Going forward: save every plan to `PLAN/<date>-<short-slug>.md` at the codebase root.
