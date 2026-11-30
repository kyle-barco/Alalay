import assert from 'node:assert/strict';
import { test } from 'node:test';
import { CONFIG_DIR, loadConfig, matchesAny, readGlobList } from '../lib/config.mjs';
import { annotatePatch, buildContext, isDocsOnly, packFiles, parsePatch, selectFiles } from '../lib/diff.mjs';
import {
  anchorLine,
  evidenceFound,
  isBlocking,
  isDuplicate,
  normalizeFindings,
  redact,
  scanSecrets,
} from '../lib/findings.mjs';
import { extractJson, chatJson, LlmError } from '../lib/llm.mjs';
import { encodeState, parseState, renderInline, renderSummary } from '../lib/report.mjs';
import { FAKE_GOOGLE_KEY, patchFor } from './helpers.mjs';

const PATCH = [
  '@@ -10,4 +10,5 @@ class A {',
  '   void a() {',
  '-    old();',
  '+    neu();',
  '+    more();',
  '   }',
  ' }',
  '\\ No newline at end of file',
].join('\n');

test('parsePatch: commentable RIGHT lines and hunks', () => {
  const p = parsePatch(PATCH);
  assert.deepEqual([...p.added], [11, 12]);
  assert.deepEqual([...p.commentable], [10, 11, 12, 13, 14]);
  assert.deepEqual(p.hunks, [{ start: 10, end: 14 }]);
});

test('annotatePatch numbers new lines and marks removed ones', () => {
  const out = annotatePatch(PATCH).split('\n');
  assert.equal(out[1], '   10     void a() {');
  assert.equal(out[2], '      -     old();');
  assert.equal(out[3], '   11 +     neu();');
});

test('globs: ** crosses folders, basename globs match anywhere', () => {
  assert.ok(matchesAny('lib/services/database/schema.dart', ['lib/services/database/**']));
  assert.ok(matchesAny('android/app/build.gradle.kts', ['android/**/*.gradle.kts']));
  assert.ok(matchesAny('android/build.gradle.kts', ['android/**/*.gradle.kts']));
  assert.ok(matchesAny('lib/a/b.g.dart', ['*.g.dart']));
  assert.ok(!matchesAny('lib/controllers/home_controller.dart', ['lib/services/**', '*.g.dart']));
  assert.ok(!matchesAny('pubspec.yaml.bak', ['pubspec.yaml']));
});

test('protected paths cover the security-critical files', () => {
  const globs = readGlobList('protected_paths.txt');
  for (const f of [
    '.github/workflows/ci.yml',
    'lib/services/database/schema.dart',
    'lib/services/privacy/lock_service.dart',
    'lib/services/ai/gemini_service.dart',
    'android/app/src/main/AndroidManifest.xml',
    'pubspec.yaml',
  ]) {
    assert.ok(matchesAny(f, globs), f);
  }
  assert.ok(!matchesAny('lib/views/screens/home/home_screen.dart', globs));
  assert.ok(CONFIG_DIR.endsWith('ai-review'));
});

test('selectFiles skips excluded, deleted and patch-less files; docs-only detection', () => {
  const exclude = readGlobList('exclude_paths.txt');
  const { reviewable, skipped } = selectFiles(
    [
      { filename: 'lib/a.dart', status: 'modified', patch: '@@ -1 +1 @@\n+x' },
      { filename: 'pubspec.lock', status: 'modified', patch: '@@ -1 +1 @@\n+x' },
      { filename: 'lib/gone.dart', status: 'removed', patch: '@@ -1 +0,0 @@\n-x' },
      { filename: 'lib/huge.dart', status: 'modified' },
      { filename: 'assets/logo.png', status: 'added' },
    ],
    exclude,
  );
  assert.deepEqual(reviewable.map((f) => f.filename), ['lib/a.dart']);
  assert.equal(skipped.length, 4);
  assert.ok(isDocsOnly([{ filename: 'README.md' }, { filename: 'PLAN/x/PRD.md' }]));
  assert.ok(!isDocsOnly([{ filename: 'README.md' }, { filename: 'lib/a.dart' }]));
  assert.ok(!isDocsOnly([]));
});

test('buildContext by depth and packFiles budget', () => {
  const text = Array.from({ length: 100 }, (_, i) => `line ${i + 1}`).join('\n');
  assert.equal(buildContext(text, [{ start: 50, end: 50 }], 'light'), '');
  const std = buildContext(text, [{ start: 50, end: 50 }], 'standard', { radius: 2 }).split('\n');
  assert.equal(std.length, 5);
  assert.match(std[0], /^\s+48 {3}line 48$/);
  assert.equal(buildContext(text, [{ start: 50, end: 50 }], 'deep').split('\n').length, 100);

  const entries = [
    { filename: 'test/b.dart', diff: 'x'.repeat(300), context: '' },
    { filename: 'lib/a.dart', diff: 'x'.repeat(300), context: 'c'.repeat(500) },
    { filename: 'lib/services/database/schema.dart', diff: 'x'.repeat(300), context: '' },
  ];
  const { included, overflow } = packFiles(entries, 1100, ['lib/services/database/**']);
  assert.deepEqual(included.map((e) => e.filename), ['lib/services/database/schema.dart', 'lib/a.dart']);
  assert.equal(included[1].context, '', 'context dropped before the file');
  assert.deepEqual(overflow.map((e) => e.filename), ['test/b.dart']);
});

test('secret scan finds keys in added lines and committed secret files; redact hides them', () => {
  const found = scanSecrets([
    { filename: 'lib/keys.dart', status: 'added', patch: patchFor(`const a = 1;\nconst k = '${FAKE_GOOGLE_KEY}';`) },
    { filename: 'android/app/google-services.json', status: 'added' },
    { filename: 'lib/old.dart', status: 'modified', patch: `@@ -1 +1 @@\n-const k = '${FAKE_GOOGLE_KEY}';\n+const k = env;` },
  ]);
  assert.equal(found.length, 2);
  assert.deepEqual([found[0].file, found[0].line, found[0].severity], ['lib/keys.dart', 2, 'CRITICAL']);
  assert.equal(found[1].line, null);
  assert.equal(redact(`key=${FAKE_GOOGLE_KEY} done`), 'key=[REDACTED] done');
  assert.ok(!renderInline({ ...found[0], fix: FAKE_GOOGLE_KEY }).includes(FAKE_GOOGLE_KEY));
});

test('evidence check and anchoring reject hallucinations and fix off-by-N lines', () => {
  const text = 'a\nfinal x = DateTime.now();\nb';
  assert.ok(evidenceFound('final x =   DateTime.now();', text));
  assert.ok(evidenceFound('    2 + final x = DateTime.now();', text));
  assert.ok(!evidenceFound('final y = clock.now();', text));
  assert.ok(!evidenceFound('x', text), 'too short to verify');
  const commentable = new Set([1, 2, 3]);
  assert.equal(anchorLine(2, '', text, commentable), 2);
  assert.equal(anchorLine(9, 'final x = DateTime.now();', text, commentable), 2);
  assert.equal(anchorLine(9, 'nothing like it', text, new Set([1])), null);
});

test('normalizeFindings validates schema, file, evidence and confidence', () => {
  const files = new Map([['lib/a.dart', { commentable: new Set([2]), text: 'a\nfinal x = DateTime.now();', patch: '' }]]);
  const { kept, dropped } = normalizeFindings(
    [
      { file: 'lib/a.dart', line: 2, severity: 'high', confidence: 'confirmed', category: 'Architecture', title: 'Uses DateTime.now()', evidence: 'final x = DateTime.now();' },
      { file: 'lib/a.dart', line: 2, severity: 'HIGH', title: 'Made up', evidence: 'final z = 3;' },
      { file: 'lib/other.dart', line: 1, severity: 'LOW', title: 'Elsewhere', evidence: 'final x = DateTime.now();' },
      { file: 'lib/a.dart', line: 2, severity: 'URGENT', title: 'Bad severity', evidence: 'final x = DateTime.now();' },
      { file: 'lib/a.dart', line: 2, severity: 'MEDIUM', title: 'No confidence given', evidence: 'final x = DateTime.now();' },
    ],
    files,
  );
  assert.deepEqual(dropped, { invalid: 1, unknownFile: 1, noEvidence: 1 });
  assert.equal(kept.length, 2);
  assert.deepEqual([kept[0].severity, kept[0].confidence, kept[0].category, kept[0].line], ['HIGH', 'confirmed', 'architecture', 2]);
  assert.equal(kept[1].confidence, 'potential');
  assert.ok(isBlocking(kept[0], ['CRITICAL', 'HIGH']));
  assert.ok(!isBlocking({ ...kept[0], confidence: 'potential' }, ['CRITICAL', 'HIGH']));
  assert.ok(!isBlocking({ ...kept[0], severity: 'MEDIUM' }, ['CRITICAL', 'HIGH']));
  assert.ok(isDuplicate({ ...kept[0], id: 'other', line: 4 }, [kept[0]]), 'same file+category within 3 lines');
  assert.ok(!isDuplicate({ ...kept[0], id: 'other', line: 9 }, [kept[0]]));
});

test('state round-trips through the summary comment', () => {
  const state = { reviewed_sha: 'abc', findings: [{ id: '123456789abc', file: 'lib/a.dart' }] };
  const body = renderSummary({ result: 'pass', headSha: 'abcdef1234', blocking: ['HIGH'], open: [], state });
  assert.deepEqual(parseState(body), state);
  assert.equal(parseState('no marker'), null);
  assert.equal(parseState(encodeState({ nope: 1 })), null);
});

test('config defaults and overrides', () => {
  const d = loadConfig({});
  assert.equal(d.model, 'gemini-flash-latest');
  assert.equal(d.autoMerge, false);
  assert.equal(d.required, true);
  assert.deepEqual(d.blocking, ['CRITICAL', 'HIGH']);
  const o = loadConfig({ AI_MODEL: 'x', AI_REVIEW_DEPTH: 'deep', AI_REVIEW_MAX_COMMENTS: 'abc', AI_REVIEW_BLOCKING_SEVERITIES: 'critical, bogus', AUTO_MERGE_ENABLED: 'TRUE' });
  assert.deepEqual([o.model, o.depth, o.maxComments, o.autoMerge], ['x', 'deep', 12, true]);
  assert.deepEqual(o.blocking, ['CRITICAL']);
});

test('extractJson accepts fenced and chatty JSON, rejects garbage', () => {
  assert.deepEqual(extractJson('```json\n{"a":1}\n```'), { a: 1 });
  assert.deepEqual(extractJson('Here you go: {"a":1} thanks'), { a: 1 });
  assert.throws(() => extractJson('nope'), (e) => e instanceof LlmError && e.code === 'invalid_json');
});

const response = (status, body, headers = {}) => ({
  ok: status >= 200 && status < 300,
  status,
  headers: { get: (k) => headers[k.toLowerCase()] ?? null },
  text: async () => (typeof body === 'string' ? body : JSON.stringify(body)),
});
const ok = (content, finish = 'stop') => response(200, { choices: [{ message: { content }, finish_reason: finish }], usage: { total_tokens: 5 } });
const llmArgs = { baseUrl: 'https://x/v1', model: 'm', apiKey: 'k', system: 's', user: 'u', maxTokens: 10, sleep: async () => {} };

test('chatJson: missing key, success, one retry on 429, then a clear error', async () => {
  await assert.rejects(chatJson({ ...llmArgs, apiKey: '' }), /AI_API_KEY/);

  let sent;
  const r = await chatJson({ ...llmArgs, fetchImpl: async (url, init) => ((sent = { url, init }), ok('{"findings":[]}')) });
  assert.deepEqual(r.json, { findings: [] });
  assert.equal(sent.url, 'https://x/v1/chat/completions');
  assert.equal(JSON.parse(sent.init.body).response_format.type, 'json_object');

  let calls = 0;
  const retried = await chatJson({ ...llmArgs, fetchImpl: async () => (++calls === 1 ? response(429, 'slow down', { 'retry-after': '1' }) : ok('{}')) });
  assert.deepEqual(retried.json, {});
  assert.equal(calls, 2);

  calls = 0;
  await assert.rejects(chatJson({ ...llmArgs, fetchImpl: async () => (++calls, response(429, 'quota')) }), /429.*quota/);
  assert.equal(calls, 2, 'retries once only');

  await assert.rejects(chatJson({ ...llmArgs, fetchImpl: async () => ok('{"a":', 'length') }), /cut off/);
  await assert.rejects(chatJson({ ...llmArgs, fetchImpl: async () => response(401, 'bad key') }), /AI_API_KEY/);
});

test('chatJson drops response_format when the provider rejects it', async () => {
  const bodies = [];
  const r = await chatJson({
    ...llmArgs,
    fetchImpl: async (_, init) => {
      bodies.push(JSON.parse(init.body));
      return bodies.length === 1 ? response(400, 'response_format not supported') : ok('{"ok":true}');
    },
  });
  assert.deepEqual(r.json, { ok: true });
  assert.equal(bodies[1].response_format, undefined);
});
