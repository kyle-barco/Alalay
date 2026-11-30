// Turns GitHub's per-file patches into what the reviewer needs: which lines
// can carry an inline comment, a line-numbered diff for the model, nearby
// context, and a size budget.
import { matchesAny } from './config.mjs';

export const DOCS_GLOBS = [
  '*.md',
  'PLAN/**',
  '.claude/**',
  '.agents/**',
  'assets/design-reference/**',
  'LICENSE',
];

const HUNK = /^@@ -\d+(?:,\d+)? \+(\d+)(?:,(\d+))? @@/;

/** Lines on the new (RIGHT) side that GitHub accepts inline comments on. */
export function parsePatch(patch = '') {
  const added = new Set();
  const commentable = new Set();
  const hunks = [];
  let line = 0;
  for (const raw of patch.split('\n')) {
    const m = HUNK.exec(raw);
    if (m) {
      line = Number(m[1]);
      const len = m[2] === undefined ? 1 : Number(m[2]);
      hunks.push({ start: line, end: line + Math.max(len, 1) - 1 });
      continue;
    }
    if (!hunks.length || raw === '' || raw.startsWith('\\')) continue;
    if (raw.startsWith('-')) continue;
    if (raw.startsWith('+')) added.add(line);
    commentable.add(line);
    line++;
  }
  return { added, commentable, hunks };
}

/** Prefixes each diff line with its new-file line number so the model cites real lines. */
export function annotatePatch(patch = '') {
  const out = [];
  let line = 0;
  let inHunk = false;
  for (const raw of patch.split('\n')) {
    const m = HUNK.exec(raw);
    if (m) {
      line = Number(m[1]);
      inHunk = true;
      out.push(raw);
      continue;
    }
    if (!inHunk || raw === '') continue;
    if (raw.startsWith('\\')) continue;
    if (raw.startsWith('-')) {
      out.push(`${' '.repeat(6)}- ${raw.slice(1)}`);
      continue;
    }
    out.push(`${String(line).padStart(5)} ${raw[0] === '+' ? '+' : ' '} ${raw.slice(1)}`);
    line++;
  }
  return out.join('\n');
}

export function isDocsOnly(files) {
  return files.length > 0 && files.every((f) => matchesAny(f.filename, DOCS_GLOBS));
}

/** Splits PR files into reviewable ones and skipped ones with a reason. */
export function selectFiles(files, excludeGlobs) {
  const reviewable = [];
  const skipped = [];
  for (const f of files) {
    if (matchesAny(f.filename, excludeGlobs)) {
      skipped.push({ filename: f.filename, reason: 'excluded (generated, lockfile or binary)' });
    } else if (f.status === 'removed') {
      skipped.push({ filename: f.filename, reason: 'deleted' });
    } else if (!f.patch) {
      skipped.push({ filename: f.filename, reason: 'binary or diff too large for GitHub' });
    } else {
      reviewable.push(f);
    }
  }
  return { reviewable, skipped };
}

/** Numbered lines around each hunk (`standard`) or the whole small file (`deep`). */
export function buildContext(fileText, hunks, depth, { radius = 20, deepMaxLines = 400 } = {}) {
  if (depth === 'light' || fileText == null) return '';
  const lines = fileText.split(/\r?\n/);
  const number = (from, to) =>
    lines
      .slice(from - 1, to)
      .map((text, i) => `${String(from + i).padStart(5)}   ${text}`)
      .join('\n');
  if (depth === 'deep' && lines.length <= deepMaxLines) return number(1, lines.length);

  const ranges = [];
  for (const h of hunks) {
    const start = Math.max(1, h.start - radius);
    const end = Math.min(lines.length, h.end + radius);
    const last = ranges[ranges.length - 1];
    if (last && start <= last.end + 1) last.end = Math.max(last.end, end);
    else ranges.push({ start, end });
  }
  return ranges.map((r) => number(r.start, r.end)).join('\n   ...\n');
}

/**
 * Orders files by risk (protected, then lib/, then the rest) and keeps adding
 * them until the character budget runs out; context is dropped before a file is.
 */
export function packFiles(entries, budget, protectedGlobs) {
  const rank = (e) =>
    matchesAny(e.filename, protectedGlobs) ? 0 : e.filename.startsWith('lib/') ? 1 : 2;
  const sorted = [...entries].sort((a, b) => rank(a) - rank(b));
  const included = [];
  const overflow = [];
  let left = budget;
  for (const e of sorted) {
    const full = e.diff.length + e.context.length + 200;
    const bare = e.diff.length + 200;
    if (full <= left) {
      included.push(e);
      left -= full;
    } else if (bare <= left) {
      included.push({ ...e, context: '' });
      left -= bare;
    } else {
      overflow.push({ filename: e.filename, reason: 'over the review size budget' });
    }
  }
  return { included, overflow };
}
