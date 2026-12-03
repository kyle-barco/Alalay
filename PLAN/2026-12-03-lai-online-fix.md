# 2026-12-03 Lai showed "Offline" on a phone with internet (tier S)

PRD: CH-10, CH-12.

**Causes**
1. A build without `--dart-define-from-file=secrets.json` uses `NullAiService`, which reported "no internet". There was no `.vscode/launch.json`, so F5 built without the key.
2. Online or offline was decided by a 2 s DNS lookup before the request. On mobile data that lookup can time out while internet works.
3. Every failure (bad key, 403, 429, 5xx, timeout) looked the same.
4. The header status refreshed only once per app start.

**Fix**
- `.vscode/launch.json` passes `secrets.json`.
- `AiService.lastFailure` (`AiFailure`) tells the controller why a call returned null. `GeminiHttpException` carries the status and Google's error code, never the body or key.
- `LaiController` always tries Gemini when "online AI" is on. The real request decides online or offline, and each failure has its own Filipino reply.
- The header refreshes when the Lai tab opens and when the app resumes.
- Connect timeout is 5 s (`AppConfig.aiConnectTimeout`).

**Not changed**
- `thinkingConfig`: the Gemini 3 docs list `minimal` as the Flash-Lite default.
- Temperature stays 0 (Google recommends 1.0 for Gemini 3).
- Basahin keeps its DNS gate (`basahin_controller.dart`).
