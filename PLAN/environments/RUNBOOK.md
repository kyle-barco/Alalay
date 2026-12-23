# Environments: release and recovery steps

| | |
|---|---|
| **Status** | Draft. The branch and tag steps work once Phases 2–5 are built |
| **Last updated** | 2026-12-23 |

## Branches

| Branch / tag | Purpose | Rules |
|---|---|---|
| `feature/*`, `fix/*` | One task, from `main` | Short-lived |
| `main` | Integrated work; makes DEV builds. **Not production** | PR only; `checks` and `build-apk` green |
| `release/X.Y` | Fixes for one release | PR only; one human approval |
| `vX.Y.Z-rc.N`, `vX.Y.Z` | STAGING build, PROD build | Maintainers only; never moved or deleted |
| `hotfix/X.Y.Z` | Urgent fix, from the production tag | PR into `release/X.Y`, then back into `main` |

## Release

```bash
git switch -c release/1.1 main && git push -u origin release/1.1
git tag -a v1.1.0-rc.1 -m "1.1.0 rc 1" && git push origin v1.1.0-rc.1
# QA on STAGING. Problems: fix by PR into release/1.1, then tag rc.2.
# Passed: tag the SAME commit.
git tag -a v1.1.0 -m "1.1.0" "v1.1.0-rc.1^{commit}" && git push origin v1.1.0
```

1. An approver checks the signed QA checklist and approves the run.
2. The build goes to the canary group: 1–2 team phones, for 24 hours.
3. Then it goes to everyone. Merge `release/1.1` back into `main`.

## Hotfix

```bash
git switch -c hotfix/1.1.1 v1.1.0        # fix + test, PR into release/1.1
git switch release/1.1 && git pull
git tag -a v1.1.1-rc.1 -m "1.1.1 rc 1" && git push origin v1.1.1-rc.1
# QA, approval and canary as above, then:
git switch -c fix/merge-1.1.1 main && git merge release/1.1    # PR into main
```

## Migration rules
- Only add tables and columns. Never drop, rename or edit a migration that has shipped.
- Test on a phone upgraded from the current PROD version, not on a fresh install.
- **Rollback means releasing a higher version.** Revert the bad commits but keep `schema.dart`: older code
  refuses a newer database.
- **Never tell a user to uninstall or clear data.** That erases everything, and there is no other copy.

## When something goes wrong

| Situation | What to do |
|---|---|
| Works in DEV, breaks in STAGING | PROD is untouched. Fix by PR into `release/X.Y` with a test and tag the next rc. If it is not quick, revert the feature from the release |
| Database problem in STAGING | Stop the release. Keep that phone as evidence. The migration has not shipped, so fix it directly, then test again on an upgraded phone |
| Critical bug in PROD | Remove the build from App Distribution, then hotfix. If online AI is the cause, disable the PROD Gemini key at once; Lai falls back to offline rules |
| Migration fails on a user's phone | The transaction keeps the old data and the app shows the startup error. Do not uninstall. Call the user about their reminders. Ship a fixed migration |
| "May problema po sa pagbukas" with no update | Restart the phone first; the data is still there. If it stays, the Keystore may be broken: collect a log before anything else |
| Gemini is down | Nothing to deploy. Calls time out and offline rules answer. Reminders never use the network |
| A DEV build holds the PROD key | The app refuses to start. Replace the key anyway: new key → release → disable the old key once users have updated. Find out how it left GitHub |
| The PROD keystore is lost | There is no fix: users could not update without losing data. This is why two people keep offline copies and test them every year |
