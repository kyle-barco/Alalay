# AI code review, CI and auto-merge

A free, self-hosted stand-in for CodeRabbit. It runs on GitHub Actions only, with no server and no paid service. Every pull request into `main` gets:

1. **CI** ([ci.yml](../workflows/ci.yml)): format, analyze, tests (including the architecture test), reviewer script tests, and a debug APK build.
2. **AI review** ([ai-review.yml](../workflows/ai-review.yml)): inline comments on the changed lines, a summary comment, and an `AI Review` commit status. It re-reviews every push.
3. **Merge gate** ([auto-merge.yml](../workflows/auto-merge.yml)): squash-merges the PR when everything is green. It is off until you switch it on.

The AI only reviews. It cannot push, approve, merge or run anything. CI still decides whether the code builds and the tests pass.

---

## One-time setup

1. **Get a Gemini API key.** In [Google AI Studio](https://aistudio.google.com/apikey), create a key. The free tier is enough.
2. **Add the secret.** In the repo, go to **Settings → Secrets and variables → Actions → New repository secret**. Name: `AI_API_KEY`. Value: the key.
3. **Allow the bot to merge (optional).** In **Settings → Actions → General → Workflow permissions**, leave "Read repository contents" selected; the workflows ask for exactly what they need. To turn on auto-merge, add the **variable** `AUTO_MERGE_ENABLED` = `true` under **Secrets and variables → Actions → Variables**.
4. **Check the model name.** The default is `gemini-flash-latest`. If Google renames it, set the `AI_MODEL` variable (see [Changing the model or provider](#changing-the-model-or-provider)).

The `Auto Merge` workflow only runs from `main`, so it starts working after this setup is merged.

> **Private repo on the free plan: `main` is not protected.** GitHub doesn't enforce branch protection or rulesets on private repos without a paid plan. Anyone with write access can still push to `main` or click Merge with failing checks. The gate only controls what the bot merges. Team rule: **always go through a PR, and never merge a red PR by hand without a second person looking.** If the repo becomes public or moves to a paid plan, add a branch protection rule for `main` that requires the `checks` and `build-apk` status checks. Don't require `AI Review`, so a maintainer can still override a false positive.

---

## How collaborators open a PR

1. Branch off `main` and commit (conventional commits, as in CLAUDE.md).
2. Before pushing, run `dart format lib/ test/`, `flutter analyze` and `flutter test`. CI fails on unformatted code.
3. Open the PR against `main`. Open it as a **draft** while it's still in progress: drafts get no CI and no AI review, which saves minutes and quota. Click **Ready for review** when done.
4. Read the AI comments. Fix real issues and push; the next review marks fixed findings ✅ and resolves their threads. If a finding is wrong, reply in its thread saying why. A maintainer can merge by hand.
5. Add the `no-auto-merge` label if you want to merge it yourself.

---

## How the AI review works

On every PR event (`opened`, `synchronize` = new commits, `reopened`, `ready_for_review`) for same-repo, non-draft PRs:

1. **Collect the diff.** It fetches the PR's changed files from the API. Excluded files ([exclude_paths.txt](exclude_paths.txt): lockfiles, generated code, assets, binaries, build output), deleted files and files too big for GitHub's diff are skipped and listed in the summary.
2. **Secret scan (no AI).** Added lines are checked for Google/GitHub/OpenAI/AWS/Slack keys and private keys. Committed `google-services.json`, keystores, `key.properties`, `local.properties` and `.env` files are flagged too. Hits are always **CRITICAL**, and secrets are replaced with `[REDACTED]` in everything sent to the AI or posted.
3. **Build a small prompt.** The prompt holds the reviewer instructions ([system_prompt.md](system_prompt.md)), the project rules distilled from CLAUDE.md ([project_rules.md](project_rules.md)), the PR title and description (marked untrusted), and each changed file's diff with line numbers, plus nearby code depending on the depth. Files are packed in risk order (protected paths, then `lib/`, then the rest) until the size budget runs out; anything left over is listed as "not reviewed". The whole repository is never sent.
4. **One AI call** returns JSON only. If the JSON is invalid, it retries once with a repair prompt.
5. **Filter out false positives** before anything is posted:
   - each finding must quote code (`evidence`) that really exists in the file, otherwise it's discarded as a hallucination;
   - the file must be in the reviewed diff;
   - the line must be a changed or context line in the diff; if the model is a few lines off, the comment moves to the line that holds the quoted code, and if no such line exists the finding goes in the summary only;
   - duplicates (same fingerprint, or same file and category within 3 lines of an open finding) are dropped;
   - at most `AI_REVIEW_MAX_COMMENTS` inline comments are posted, most severe first.
6. **Post** one PR review with the inline comments, update the single summary comment in place, and set the `AI Review` commit status.

### Inline comments

Each comment shows the severity, the title, **Confirmed** or **Potential risk (not verified)**, what's wrong, why it matters, the suggested fix, and sometimes a GitHub `suggestion` block you can apply with one click.

### Summary comment

There is one summary comment per PR, edited on every run. It shows the result, a severity table (open vs new this push), how many findings were resolved this push, the open findings with links, the main risks, the files reviewed and not reviewed (with reasons), how many model findings were discarded and why, a recommendation, and **Safe to merge: Yes/No**. The review state is stored in a hidden marker at the bottom. Only a bot-authored summary is trusted, so a human comment can't fake it.

### Re-reviews (new commits)

- Only files changed since the last reviewed commit are sent again (incremental). After a force-push it falls back to the whole PR.
- Earlier findings are **resolved** automatically when their file left the PR or their quoted code is gone. Otherwise the model is asked whether each one is `resolved` or `still_present`.
- Resolved findings get a "✅ Resolved in `abc1234`" reply and their thread is resolved.
- Findings already open are never posted again. New ones are marked *new* in the summary.

### Severity

| Level | Meaning | Blocks auto-merge? |
|---|---|---|
| 🔴 CRITICAL | Security hole, leaked secret, data loss/corruption, a stored dose, locking Home/Lai/reminders | Yes, if confirmed |
| 🟠 HIGH | Real bug or crash, broken flow, privacy rule broken, layer violation | Yes, if confirmed |
| 🟡 MEDIUM | Edge-case bug risk, architecture, meaningful performance/maintainability, accessibility | No |
| 🔵 LOW | Small, clearly useful improvement | No |

Only **confirmed** findings at the blocking levels (`AI_REVIEW_BLOCKING_SEVERITIES`, default `CRITICAL,HIGH`) set `AI Review` to failure. "Potential" findings never block.

### Prompt-injection safety

The PR title, description, diffs and code are wrapped in `<untrusted_…>` tags, and the instructions tell the model never to follow them. Even a fooled model can only return JSON: the script validates it and posts comments, and it has no tools, no write access to code, and no way to merge. The workflow uses `pull_request` (not `pull_request_target`), so **fork PRs never see the API key** and are skipped. Same-repo collaborators are trusted with secrets by GitHub's design, because they could add a workflow on any branch.

---

## Auto-merge gate

Runs when `CI` or `AI Review` finishes (or manually: **Actions → Auto Merge → Run workflow** with a PR number). The gate always runs the copy of itself on `main`, so a PR can't change the rules that judge it. It merges only if **all** of these hold:

1. `AUTO_MERGE_ENABLED` is `true`.
2. The PR is open, targets `main`, is not a draft, comes from this repo (not a fork), and has no `no-auto-merge` label.
3. **No protected file changed** (see below). Otherwise it adds the `needs-human-approval` label, posts one explanation comment, and stops.
4. The latest `checks` and `build-apk` runs succeeded (or were skipped for a docs-only PR), and no other check is failing or still running.
5. The `AI Review` status is `success`, meaning the review completed with no confirmed CRITICAL/HIGH open. (Skipped if `AI_REVIEW_REQUIRED=false`.)
6. GitHub reports no merge conflicts.
7. The squash merge is pinned to the exact commit that was checked, so a push that lands in between is never merged unreviewed.

### Protected files (human merge only)

Listed in [protected_paths.txt](protected_paths.txt). These PRs still get CI and an AI review, but a maintainer must review and merge them:

- CI/CD and reviewer config (`.github/**`), `CLAUDE.md`, `.claude/settings.json`
- Encrypted DB, key handling, schema and migrations (`lib/services/database/**`, `settings_repository.dart`)
- PIN/biometric lock (`lib/services/privacy/**`)
- AI layer, prompts, model config (`lib/services/ai/**`, `app_config.dart`, `prompts.dart`)
- Safety rules and the dose guard (`safety_rules.dart`, `validation_exception.dart`)
- Android permissions, Gradle and signing (`AndroidManifest.xml`, `android/**/*.gradle.kts`, `android/gradle/**`)
- Dependencies and ignore rules (`pubspec.yaml`, `pubspec.lock`, `.gitignore`)

Edit the file to add or remove paths. (`**` crosses folders, `*` doesn't, and a pattern without `/` matches the file name anywhere.)

---

## Configuration

Secret: **`AI_API_KEY`** (required for AI review). Everything else is an optional repository **variable**:

| Variable | Default | What it does |
|---|---|---|
| `AI_BASE_URL` | `https://generativelanguage.googleapis.com/v1beta/openai/` | OpenAI-compatible endpoint |
| `AI_MODEL` | `gemini-flash-latest` | Model name at that endpoint |
| `AI_REASONING_EFFORT` | *(unset)* | Sent as `reasoning_effort` if set (`low`/`medium`/`high`; Gemini also accepts `none`) |
| `AI_REVIEW_DEPTH` | `standard` | `light` = diff only · `standard` = diff + 20 lines around each change · `deep` = diff + whole changed files up to 400 lines |
| `AI_REVIEW_MAX_INPUT_CHARS` | `120000` | Prompt size cap (≈30k tokens). Files beyond it are listed as not reviewed |
| `AI_REVIEW_MAX_OUTPUT_TOKENS` | `8192` | Answer size cap (thinking models use part of it) |
| `AI_REVIEW_MAX_COMMENTS` | `12` | Max inline comments per run |
| `AI_REVIEW_BLOCKING_SEVERITIES` | `CRITICAL,HIGH` | Confirmed findings at these levels fail `AI Review` |
| `AI_REVIEW_SKIP_DOCS` | `true` | Docs-only PRs (`*.md`, `PLAN/`, `.claude/`, `.agents/`, design refs) skip the AI call |
| `AI_REVIEW_ENABLED` | `true` | `false` = no AI call; `AI Review` reports success "disabled" |
| `AI_REVIEW_REQUIRED` | `true` | `false` = an AI outage doesn't block auto-merge (a found secret still does) |
| `AUTO_MERGE_ENABLED` | `false` | `true` turns the merge gate on |

### Changing the model or provider

Any OpenAI-compatible chat API works. Change `AI_BASE_URL` and `AI_MODEL`, and put that provider's key in `AI_API_KEY`:

| Provider | `AI_BASE_URL` | Notes |
|---|---|---|
| Google Gemini (default) | `https://generativelanguage.googleapis.com/v1beta/openai/` | Free tier; large context |
| OpenRouter | `https://openrouter.ai/api/v1/` | Some `:free` models; limits change often |
| Groq | `https://api.groq.com/openai/v1/` | Free tier; fast; smaller context on some models |
| GitHub Models | `https://models.github.ai/inference/` | Needs a PAT with `models:read`; the free tier caps input at about 8k tokens, so only small PRs fit |
| OpenAI | `https://api.openai.com/v1/` | Paid |

If a provider rejects `response_format`, the script retries once without it. To tune what the reviewer looks for, edit [system_prompt.md](system_prompt.md) (how to review) or [project_rules.md](project_rules.md) (Alalay's rules). Keep `project_rules.md` in step with CLAUDE.md.

---

## Cost and limits

- **AI:** one call per push to a ready PR. A typical PR is about 10–20k input tokens (instructions ≈3k, plus diff and context) and 1–4k output tokens. Docs-only PRs, drafts and pushes that only touch excluded files make no call, and incremental re-reviews send only the files that changed. On Gemini's free tier this costs nothing; the daily request and per-minute token limits change over time, so check the rate-limit page in AI Studio. If you ever move to a paid key, a Flash-class model costs roughly half a US cent per review.
- **Free-tier privacy:** on Gemini's free tier, Google may use what you send (your diffs) to improve its products. The code holds no user data, and secrets are redacted before sending, but switch to a paid key or another provider if that isn't acceptable.
- **Keeping it cheap:** set `AI_REVIEW_DEPTH=light`, lower `AI_REVIEW_MAX_INPUT_CHARS`, keep PRs small, use drafts while working, or set `AI_REVIEW_ENABLED=false` temporarily.
- **Actions minutes (private repo, free plan: 2,000/month):** about 1 minute for the review, 4–6 minutes for `checks`, 6–10 minutes for `build-apk` (cached runs are faster), so roughly 12–15 minutes per push to a ready PR, or about 130–160 pushes a month. Docs-only PRs skip the Flutter jobs. Concurrency settings cancel runs made outdated by a newer push. Check usage under **Settings → Billing**.

---

## Turning things off

- **Stop AI review:** set the variable `AI_REVIEW_ENABLED=false`, or disable the "AI Review" workflow under **Actions**.
- **Stop auto-merge:** delete `AUTO_MERGE_ENABLED` or set it to anything other than `true`. For one PR only, add the `no-auto-merge` label.
- **Let merges continue when the AI is down:** `AI_REVIEW_REQUIRED=false`.

---

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Summary says "AI_API_KEY secret is not set" | Add the secret (setup step 2), then re-run the AI Review workflow |
| "HTTP 429 (rate limit or daily free quota reached)" | Free quota used up. Wait and re-run, use `light` depth, or switch provider |
| "HTTP 404 (check AI_MODEL and AI_BASE_URL)" | The model name changed or is wrong; set `AI_MODEL` |
| "AI output was cut off" | Raise `AI_REVIEW_MAX_OUTPUT_TOKENS`, set `AI_REASONING_EFFORT=low`, or lower the input size |
| "AI answer was not a valid JSON object" (twice) | A weak or overloaded model. Re-run, or pick a stronger model |
| Finding shows in the summary but has no inline comment | Its line wasn't in the diff, or the comment cap was reached. Expected |
| "N model finding(s) discarded" | The model quoted code that doesn't exist, or flagged files outside the diff. The filter is working |
| Gate says "required check has not run yet" | Normal while CI runs; the gate re-runs when CI or AI Review finishes |
| Gate didn't run at all | `AUTO_MERGE_ENABLED` isn't `true`, or the workflow isn't on `main` yet |
| Gate says "GitHub refused the merge" | New commits arrived, or GitHub blocked it. Re-run after the next CI pass |
| PR touches `.github/workflows/` | Always a human merge: protected, and `GITHUB_TOKEN` can't merge workflow changes anyway |
| CI `checks` fails on Format | Run `dart format lib/ test/` and push |

Logs: **Actions →** the run **→** the step. They show the prompt size, token usage and decisions, never keys or prompt contents.

---

## Files

| Path | Role |
|---|---|
| `.github/workflows/ci.yml` | Flutter CI |
| `.github/workflows/ai-review.yml` | Runs the reviewer on PR events |
| `.github/workflows/auto-merge.yml` | Merge gate (runs from `main`) |
| `.github/scripts/ai-review/review.mjs` | Review orchestration |
| `.github/scripts/ai-review/merge-gate.mjs` | Merge conditions |
| `.github/scripts/ai-review/lib/` | GitHub client, LLM adapter, diff parsing, finding filters, comment rendering, config |
| `.github/scripts/ai-review/test/` | `node --test .github/scripts/ai-review/test/*.test.mjs` (also run in CI) |
| `.github/ai-review/*` | Prompt, project rules, protected and excluded paths, this doc |

The scripts use only Node's standard library (Node is preinstalled on GitHub runners), so there is nothing to install or keep updated. Actions are pinned to commit SHAs; to update one, look up the new tag's SHA with `git ls-remote --tags https://github.com/<owner>/<action>`.
