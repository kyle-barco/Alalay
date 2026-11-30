# AI code review, CI and auto-merge

| | |
|---|---|
| Status | Built, live check pending |
| Last updated | 2026-11-30 |
| Tier | S (tooling, no PRD IDs, no app code) |

**Why:** the team can't pay for CodeRabbit. Every PR into `main` should get Flutter CI, an AI review with inline comments and re-reviews, and a merge gate that only squash-merges clean, non-sensitive PRs.

**Decisions (user, 2026-11-30):** Gemini free tier through its OpenAI-compatible endpoint (provider swappable by variables); repo is private on the free plan, so branch protection isn't enforced and the gate only controls bot merges; PRs touching protected paths are never auto-merged.

**Implementation notes:**
- Scripts are Node (stdlib only), not Python as first planned: no Python on the dev laptop, and Node is preinstalled on runners with `fetch` and `node --test` built in.
- The two files that failed `dart format` were formatted so CI starts green.
- Workflows: `ci.yml`, `ai-review.yml`, `auto-merge.yml`. Config and docs: `.github/ai-review/`.

**Verified locally:** 32 reviewer tests (`node --test .github/scripts/ai-review/test/*.test.mjs`), workflow YAML parsed and structure-checked, `flutter pub get --enforce-lockfile`, `dart format --set-exit-if-changed`, `flutter analyze`, `flutter test` (418 pass).

**Not verified:** live GitHub Actions runs, the Linux APK build (compileSdk 37 download on the runner), a live Gemini call, and thread resolving with `GITHUB_TOKEN`.

**Next action (user):** add the `AI_API_KEY` secret, merge this PR by hand, open a throwaway PR to watch a full run, then set `AUTO_MERGE_ENABLED=true`. Full guide: [.github/ai-review/README.md](../.github/ai-review/README.md).
