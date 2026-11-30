// Auto-merge gate. Run by .github/workflows/auto-merge.yml from the default
// branch only; it reads PR metadata through the API and never runs PR code.
import { readFileSync } from 'node:fs';
import { pathToFileURL } from 'node:url';
import { loadConfig, matchesAny, readGlobList } from './lib/config.mjs';
import { GitHub, GitHubError } from './lib/github.mjs';

export const REQUIRED_CHECKS = ['checks', 'build-apk'];
export const AI_STATUS = 'AI Review';
export const HUMAN_LABEL = 'needs-human-approval';
export const OPT_OUT_LABEL = 'no-auto-merge';
const GATE_MARKER = '<!-- ai-merge-gate -->';
const FAILED = new Set(['failure', 'timed_out', 'cancelled', 'action_required', 'startup_failure', 'stale']);

/** Returns { merged: boolean, reason: string }. */
export async function runGate({
  gh,
  cfg,
  repo,
  prNumber,
  protectedGlobs,
  log = console.log,
  sleep = (ms) => new Promise((r) => setTimeout(r, ms)),
}) {
  const api = `/repos/${repo}`;
  const stop = (reason) => {
    log(`Not merging PR #${prNumber}: ${reason}`);
    return { merged: false, reason };
  };

  if (!cfg.autoMerge) return stop('AUTO_MERGE_ENABLED is not "true"');
  let pr = await gh.request('GET', `${api}/pulls/${prNumber}`);
  if (pr.state !== 'open') return stop('PR is not open');
  if (pr.base.ref !== 'main') return stop(`PR targets ${pr.base.ref}, not main`);
  if (pr.draft) return stop('PR is a draft');
  if (pr.head.repo?.full_name !== repo) return stop('PR comes from a fork');
  const labels = pr.labels.map((l) => l.name);
  if (labels.includes(OPT_OUT_LABEL)) return stop(`label "${OPT_OUT_LABEL}" is set`);
  const sha = pr.head.sha;

  const files = await gh.paginate(`${api}/pulls/${prNumber}/files`);
  const sensitive = files.map((f) => f.filename).filter((f) => matchesAny(f, protectedGlobs));
  if (sensitive.length) {
    if (!labels.includes(HUMAN_LABEL)) {
      await gh.request('POST', `/repos/${repo}/issues/${prNumber}/labels`, { labels: [HUMAN_LABEL] });
    }
    await upsertGateComment(gh, repo, prNumber, [
      GATE_MARKER,
      '### 🔒 Human review required',
      'This PR changes protected files, so it will **not** be merged automatically, even when CI and the AI review pass. A maintainer must review it and merge it by hand.',
      '',
      ...sensitive.slice(0, 30).map((f) => `- \`${f}\``),
    ].join('\n'));
    return stop(`protected files changed: ${sensitive.join(', ')}`);
  }

  // CI: latest run of each check name on the head commit.
  const runs = await gh.paginate(`${api}/commits/${sha}/check-runs`, 'check_runs');
  const latest = new Map();
  for (const r of runs) if (!latest.has(r.name) || r.id > latest.get(r.name).id) latest.set(r.name, r);
  for (const name of REQUIRED_CHECKS) {
    const r = latest.get(name);
    if (!r) return stop(`required check "${name}" has not run yet`);
    if (r.status !== 'completed') return stop(`required check "${name}" is ${r.status}`);
    if (!['success', 'skipped'].includes(r.conclusion)) return stop(`required check "${name}" concluded ${r.conclusion}`);
  }
  const failing = [...latest.values()].filter((r) => r.status === 'completed' && FAILED.has(r.conclusion));
  if (failing.length) return stop(`check(s) failing: ${failing.map((r) => r.name).join(', ')}`);
  const pending = [...latest.values()].filter((r) => r.status !== 'completed');
  if (pending.length) return stop(`check(s) still running: ${pending.map((r) => r.name).join(', ')}`);

  if (cfg.required) {
    const combined = await gh.request('GET', `${api}/commits/${sha}/status`);
    const ai = combined.statuses.find((s) => s.context === AI_STATUS); // newest first
    if (!ai) return stop('AI review has not reported yet');
    if (ai.state !== 'success') return stop(`AI review is "${ai.state}": ${ai.description ?? ''}`);
  }

  for (let i = 0; pr.mergeable === null && i < 3; i++) {
    await sleep(5000);
    pr = await gh.request('GET', `${api}/pulls/${prNumber}`);
  }
  if (pr.head.sha !== sha) return stop('new commits arrived while checking');
  if (pr.mergeable !== true || pr.mergeable_state === 'dirty') {
    return stop(`not mergeable (state: ${pr.mergeable_state}); resolve conflicts`);
  }

  try {
    await gh.request('PUT', `${api}/pulls/${prNumber}/merge`, {
      merge_method: 'squash',
      sha, // refuses to merge if the branch moved past what was checked
      commit_title: `${pr.title} (#${prNumber})`,
    });
  } catch (err) {
    if (err instanceof GitHubError && [405, 409, 422].includes(err.status)) return stop(`GitHub refused the merge: ${err.message}`);
    throw err;
  }
  log(`Squash-merged PR #${prNumber} at ${sha.slice(0, 7)}.`);
  return { merged: true, reason: 'all conditions met' };
}

async function upsertGateComment(gh, repo, n, body) {
  const comments = await gh.paginate(`/repos/${repo}/issues/${n}/comments`);
  const existing = comments.find((c) => c.user?.type === 'Bot' && c.body?.includes(GATE_MARKER));
  if (existing) {
    if (existing.body !== body) await gh.request('PATCH', `/repos/${repo}/issues/comments/${existing.id}`, { body });
  } else {
    await gh.request('POST', `/repos/${repo}/issues/${n}/comments`, { body });
  }
}

/** PR numbers from a workflow_run (falls back to commit lookup) or workflow_dispatch input. */
export async function findPrNumbers({ gh, repo, event, input }) {
  if (input) return [Number(input)];
  const run = event.workflow_run;
  if (!run || run.event !== 'pull_request') return [];
  const listed = (run.pull_requests ?? []).map((p) => p.number);
  if (listed.length) return listed;
  const prs = await gh.request('GET', `/repos/${repo}/commits/${run.head_sha}/pulls`);
  return prs.filter((p) => p.state === 'open').map((p) => p.number);
}

async function main() {
  const gh = new GitHub({ token: process.env.GITHUB_TOKEN });
  const repo = process.env.GITHUB_REPOSITORY;
  const event = JSON.parse(readFileSync(process.env.GITHUB_EVENT_PATH, 'utf8'));
  const numbers = await findPrNumbers({ gh, repo, event, input: process.env.PR_NUMBER });
  if (!numbers.length) console.log('No open PR for this run.');
  for (const prNumber of numbers) {
    await runGate({ gh, cfg: loadConfig(), repo, prNumber, protectedGlobs: readGlobList('protected_paths.txt') });
  }
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  main().catch((err) => {
    console.error(`Merge gate failed: ${err.message}`);
    process.exit(1);
  });
}
