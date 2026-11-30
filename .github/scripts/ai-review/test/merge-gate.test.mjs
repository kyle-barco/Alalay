import assert from 'node:assert/strict';
import { test } from 'node:test';
import { loadConfig, readGlobList } from '../lib/config.mjs';
import { GitHubError } from '../lib/github.mjs';
import { findPrNumbers, runGate } from '../merge-gate.mjs';
import { fakeGitHub } from './helpers.mjs';

const REPO = 'acme/app';
const SHA = 'c'.repeat(40);
const protectedGlobs = readGlobList('protected_paths.txt');

const basePr = {
  number: 3,
  state: 'open',
  draft: false,
  title: 'Add thing',
  base: { ref: 'main' },
  head: { sha: SHA, repo: { full_name: REPO } },
  labels: [],
  mergeable: true,
  mergeable_state: 'clean',
};
const greenRuns = [
  { id: 1, name: 'checks', status: 'completed', conclusion: 'success' },
  { id: 2, name: 'build-apk', status: 'completed', conclusion: 'success' },
  { id: 3, name: 'changes', status: 'completed', conclusion: 'success' },
  { id: 4, name: 'ai-review', status: 'completed', conclusion: 'success' },
];

function setup({ pr = {}, prSequence, files = [{ filename: 'lib/views/x.dart' }], runs = greenRuns, aiState = 'success', merge } = {}) {
  let n = 0;
  return fakeGitHub([
    ['GET', /\/pulls\/3$/, () => (prSequence ? prSequence[Math.min(n++, prSequence.length - 1)] : { ...basePr, ...pr })],
    ['GET', /\/pulls\/3\/files$/, files],
    ['GET', /\/check-runs$/, { check_runs: runs }],
    ['GET', /\/commits\/.+\/status$/, { statuses: aiState ? [{ context: 'AI Review', state: aiState, description: 'd' }] : [] }],
    ['PUT', /\/pulls\/3\/merge$/, merge ?? {}],
    ['POST', /\/issues\/3\/labels$/, {}],
    ['GET', /\/issues\/3\/comments$/, []],
    ['POST', /\/issues\/3\/comments$/, {}],
  ]);
}
const on = loadConfig({ AUTO_MERGE_ENABLED: 'true' });
const gate = (gh, cfg = on) => runGate({ gh, cfg, repo: REPO, prNumber: 3, protectedGlobs, log: () => {}, sleep: async () => {} });

test('all green: squash merges pinned to the checked head SHA', async () => {
  const gh = setup();
  const r = await gate(gh);
  assert.equal(r.merged, true);
  const put = gh.called('PUT', /\/merge$/)[0].body;
  assert.deepEqual([put.merge_method, put.sha], ['squash', SHA]);
});

test('kill switch, closed, wrong base, draft, fork and opt-out label all stop the merge', async () => {
  const cases = [
    [loadConfig({}), {}, /AUTO_MERGE_ENABLED/],
    [on, { state: 'closed' }, /not open/],
    [on, { base: { ref: 'dev' } }, /targets dev/],
    [on, { draft: true }, /draft/],
    [on, { head: { sha: SHA, repo: { full_name: 'evil/app' } } }, /fork/],
    [on, { labels: [{ name: 'no-auto-merge' }] }, /no-auto-merge/],
  ];
  for (const [cfg, pr, reason] of cases) {
    const gh = setup({ pr });
    const r = await gate(gh, cfg);
    assert.equal(r.merged, false);
    assert.match(r.reason, reason);
    assert.equal(gh.called('PUT', /\/merge$/).length, 0);
  }
});

test('protected files: labelled for a human, explained once, never merged', async () => {
  const gh = setup({ files: [{ filename: 'lib/views/x.dart' }, { filename: 'lib/services/database/schema.dart' }] });
  const r = await gate(gh);
  assert.equal(r.merged, false);
  assert.match(r.reason, /schema\.dart/);
  assert.deepEqual(gh.called('POST', /\/labels$/)[0].body, { labels: ['needs-human-approval'] });
  assert.match(gh.called('POST', /\/issues\/3\/comments$/)[0].body.body, /Human review required/);
  assert.equal(gh.called('PUT', /\/merge$/).length, 0);
});

test('failed, missing or running CI blocks; docs-only skipped jobs pass', async () => {
  const replace = (name, patch) => greenRuns.map((r) => (r.name === name ? { ...r, ...patch } : r));
  const blocked = [
    [replace('checks', { conclusion: 'failure' }), /checks" concluded failure/],
    [greenRuns.filter((r) => r.name !== 'build-apk'), /build-apk" has not run/],
    [replace('build-apk', { status: 'in_progress', conclusion: null }), /build-apk" is in_progress/],
    [replace('ai-review', { conclusion: 'failure' }), /failing: ai-review/],
    [replace('ai-review', { status: 'queued', conclusion: null }), /still running: ai-review/],
  ];
  for (const [runs, reason] of blocked) {
    const r = await gate(setup({ runs }));
    assert.equal(r.merged, false);
    assert.match(r.reason, reason);
  }
  const rerun = [...greenRuns, { id: 9, name: 'checks', status: 'completed', conclusion: 'success' }, { id: 0, name: 'checks', status: 'completed', conclusion: 'failure' }];
  assert.equal((await gate(setup({ runs: rerun }))).merged, true, 'latest run per name wins');
  const docs = replace('checks', { conclusion: 'skipped' }).map((r) => (r.name === 'build-apk' ? { ...r, conclusion: 'skipped' } : r));
  assert.equal((await gate(setup({ runs: docs }))).merged, true);
});

test('AI review must be success unless AI_REVIEW_REQUIRED=false', async () => {
  for (const [aiState, reason] of [['failure', /"failure"/], ['error', /"error"/], ['pending', /"pending"/], [null, /not reported/]]) {
    const r = await gate(setup({ aiState }));
    assert.equal(r.merged, false);
    assert.match(r.reason, reason);
  }
  const r = await gate(setup({ aiState: 'failure' }), loadConfig({ AUTO_MERGE_ENABLED: 'true', AI_REVIEW_REQUIRED: 'false' }));
  assert.equal(r.merged, true);
});

test('conflicts block; unknown mergeability is re-polled; new commits abort', async () => {
  assert.match((await gate(setup({ pr: { mergeable: false, mergeable_state: 'dirty' } }))).reason, /conflicts/);
  const polled = await gate(setup({ prSequence: [{ ...basePr, mergeable: null }, { ...basePr, mergeable: null }, basePr] }));
  assert.equal(polled.merged, true);
  const moved = await gate(setup({ prSequence: [{ ...basePr, mergeable: null }, { ...basePr, head: { ...basePr.head, sha: 'd'.repeat(40) } }] }));
  assert.match(moved.reason, /new commits/);
});

test('GitHub refusing the merge is reported, not thrown', async () => {
  const gh = setup({ merge: () => { throw new GitHubError(405, 'Head branch was modified'); } });
  const r = await gate(gh);
  assert.equal(r.merged, false);
  assert.match(r.reason, /refused.*modified/);
});

test('findPrNumbers: dispatch input, workflow_run list, commit fallback, non-PR runs ignored', async () => {
  const gh = fakeGitHub([['GET', /\/commits\/.+\/pulls$/, [{ number: 8, state: 'open' }, { number: 2, state: 'closed' }]]]);
  assert.deepEqual(await findPrNumbers({ gh, repo: REPO, event: {}, input: '5' }), [5]);
  assert.deepEqual(await findPrNumbers({ gh, repo: REPO, event: { workflow_run: { event: 'pull_request', pull_requests: [{ number: 4 }] } } }), [4]);
  assert.deepEqual(await findPrNumbers({ gh, repo: REPO, event: { workflow_run: { event: 'pull_request', head_sha: SHA, pull_requests: [] } } }), [8]);
  assert.deepEqual(await findPrNumbers({ gh, repo: REPO, event: { workflow_run: { event: 'push' } } }), []);
});
