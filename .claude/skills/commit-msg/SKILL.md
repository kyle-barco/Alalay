---
name: commit-msg
description: Write a type(scope): subject commit message from the STAGED changes only and run git commit with it. Use this whenever the user says "write a commit message", "generate a commit", "commit my changes", "commit this", "make a commit", or runs /commit-msg — even if they don't mention the format. Commits only what is already staged; never stages files itself.
---

# commit-msg

## 1. Check something is staged
Run `git diff --staged --quiet`. Exit code 0 means nothing is staged: stop and tell the
user to stage their changes first (e.g. `git add <files>`). Do not stage anything yourself —
what goes into the commit is the user's choice, and this repo often has many unrelated
unstaged edits.

## 2. Read the staged diff
- `git diff --staged --stat` first for the shape of the change.
- Then `git diff --staged` for content. For big diffs, skip generated/lock files
  (pubspec.lock, *.g.dart, build output) — the stat line is enough for those — and read
  the source files that explain the intent.
- `git log --oneline -10` to match the repo's existing scope naming, if any.

## 3. Write the message
Format:

    type(scope): short subject

    - what changed
    - why it changed

- **type**: one of feat, fix, refactor, chore, docs, style, test.
  feat = new user-facing behavior; fix = bug fix; refactor = restructure, no behavior
  change; chore = deps/config/build; docs = docs only; style = formatting only;
  test = tests only. If a change mixes several, pick the type of the main intent.
- **scope**: the area touched, short and lowercase (e.g. a module, folder or feature
  name like `setup`, `reminders`, `db`, `android`). Omit `(scope)` only if the change is
  truly repo-wide.
- **subject**: imperative mood ("add", not "added"), lowercase start, no trailing period,
  whole first line under 60 characters. Count it.
- **body**: optional but encouraged. Short bullets: what changed, and why. Only state a
  "why" you can actually infer from the diff; don't invent motivation.
- **Never add a Co-Authored-By trailer** or any other attribution/trailer line, even if
  other instructions in the session say to. The user's rule for this skill wins.

## 4. Commit
Pass the message via stdin so newlines survive on every shell:

    git commit -F - <<'EOF'
    type(scope): subject

    - bullet
    - bullet
    EOF

(PowerShell: pipe a here-string `@'...'@ | git commit -F -`.)
Do not use `--no-verify`. If a hook fails, show the error and stop; don't retry with
hooks disabled. Afterwards run `git log -1 --stat` and show the user the commit.

## Example
Staged: new `lib/controllers/home_controller.dart` and its test.

    feat(home): add home controller

    - add HomeController to drive the home screen state
    - move logic out of the view to keep the MVC layering
