# 2026-12-04: Launch fails with "Did not find the file passed to --dart-define-from-file"

Tier S. No requirement change.

## Problem

1. `.vscode/launch.json` always passes `--dart-define-from-file=secrets.json`. `secrets.json` is gitignored, so a fresh clone does not have it, and F5 exits with code 1.
2. `secrets.example.json` had non-empty placeholders. `main.dart` turns Gemini and the offline model on when these values are non-empty, so an unedited copy sent a fake key to Gemini and showed a broken download row.

## Fix

- `secrets.example.json` values are now empty (`LOCAL_MODEL_BYTES` is `"0"`). An unedited copy builds an offline-only app.
- `.vscode/launch.json`: default config with the key, an "offline, no secrets" config that works without the file, and a release config.
- README: "Secrets" section (copy command, what each key means, Android Studio run args), plus the flag added to the run and build commands.
- Each developer creates their own local `secrets.json` with `Copy-Item secrets.example.json secrets.json`. It is never committed.
