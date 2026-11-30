// Turns raw model output into findings we are willing to post: schema check,
// evidence check (anti-hallucination), anchoring, dedupe, severity rules,
// plus a deterministic secret scan and redaction.
import { createHash } from 'node:crypto';
import { SEVERITIES, matchesAny } from './config.mjs';

const SECRET_PATTERNS = [
  [/AIza[0-9A-Za-z_-]{35}/g, 'Google API key'],
  [/\bgh[pousr]_[A-Za-z0-9]{36,}/g, 'GitHub token'],
  [/\bgithub_pat_[A-Za-z0-9_]{50,}/g, 'GitHub token'],
  [/\bsk-(?:proj-|ant-)?[A-Za-z0-9_-]{20,}/g, 'API secret key'],
  [/\bAKIA[0-9A-Z]{16}\b/g, 'AWS access key'],
  [/\bxox[abprs]-[A-Za-z0-9-]{10,}/g, 'Slack token'],
  [/-----BEGIN (?:[A-Z]+ )?PRIVATE KEY-----/g, 'private key'],
];

const SECRET_FILES = [
  'google-services.json',
  'GoogleService-Info.plist',
  '*.jks',
  '*.keystore',
  'key.properties',
  'local.properties',
  '.env',
  '.env.*',
];

export function redact(text) {
  if (typeof text !== 'string') return text;
  return SECRET_PATTERNS.reduce((t, [re]) => t.replace(re, '[REDACTED]'), text);
}

export function fingerprint(file, category, title) {
  const norm = (s) => String(s ?? '').toLowerCase().replace(/[^a-z0-9]+/g, '');
  return createHash('sha1')
    .update(`${file}|${norm(category)}|${norm(title)}`)
    .digest('hex')
    .slice(0, 12);
}

/** Secrets in added lines and committed secret files are always CRITICAL and never need the model. */
export function scanSecrets(files) {
  const out = [];
  for (const f of files) {
    if (f.status !== 'removed' && matchesAny(f.filename, SECRET_FILES)) {
      out.push(secretFinding(f.filename, null, `Sensitive file committed: ${f.filename}`,
        'This file holds signing keys, SDK paths or service credentials and must never be in git.',
        `Remove it from the PR, add it to .gitignore, and rotate anything it contained.`));
      continue;
    }
    if (!f.patch) continue;
    let line = 0;
    let seenHunk = false;
    for (const raw of f.patch.split('\n')) {
      const m = /^@@ -\d+(?:,\d+)? \+(\d+)/.exec(raw);
      if (m) {
        line = Number(m[1]);
        seenHunk = true;
        continue;
      }
      if (!seenHunk || raw === '' || raw.startsWith('\\') || raw.startsWith('-')) continue;
      if (raw.startsWith('+')) {
        const hit = SECRET_PATTERNS.find(([re]) => new RegExp(re.source).test(raw));
        if (hit) {
          out.push(secretFinding(f.filename, line, `Hardcoded ${hit[1]}`,
            'A credential pushed to git is exposed to everyone with repo access and stays in history.',
            'Remove it, load it from secure storage or CI secrets instead, and rotate the key now.'));
        }
      }
      line++;
    }
  }
  return out;
}

function secretFinding(file, line, title, why, fix) {
  return {
    id: fingerprint(file, 'security', title),
    file,
    line,
    severity: 'CRITICAL',
    confidence: 'confirmed',
    category: 'security',
    title,
    problem: 'Found by the deterministic secret scan.',
    why,
    fix,
    evidence: '[REDACTED]',
    source: 'secret-scan',
  };
}

const collapse = (s) => String(s).replace(/\s+/g, ' ').trim();

/** Strips the line numbers / diff markers the model may copy from the annotated diff. */
export function cleanEvidence(evidence) {
  return String(evidence ?? '')
    .split('\n')
    .map((l) => l.replace(/^\s*\d+\s+[+ ]\s?/, '').replace(/^[+]/, ''))
    .join('\n');
}

export function evidenceFound(evidence, fileText, patch) {
  const needle = collapse(cleanEvidence(evidence));
  if (needle.length < 4) return false;
  const haystack = fileText ?? (patch || '').split('\n').map((l) => l.slice(1)).join('\n');
  return collapse(haystack).includes(needle);
}

/** Returns a commentable line for the finding, moving it onto the evidence line if the model was off by a few. */
export function anchorLine(line, evidence, fileText, commentable) {
  if (commentable.has(line)) return line;
  if (fileText == null) return null;
  const first = collapse(cleanEvidence(evidence).split('\n').find((l) => l.trim()) ?? '');
  if (first.length < 4) return null;
  const lines = fileText.split(/\r?\n/);
  let best = null;
  lines.forEach((text, i) => {
    const n = i + 1;
    if (commentable.has(n) && collapse(text).includes(first)) {
      if (best === null || Math.abs(n - line) < Math.abs(best - line)) best = n;
    }
  });
  return best;
}

/**
 * Validates and filters model findings. `files` maps filename to
 * { commentable: Set, text: string|null, patch: string }.
 * Returns kept findings plus counts of what was dropped and why.
 */
export function normalizeFindings(raw, files) {
  const kept = [];
  const dropped = { invalid: 0, unknownFile: 0, noEvidence: 0 };
  for (const f of Array.isArray(raw) ? raw : []) {
    const severity = String(f?.severity ?? '').toUpperCase();
    const title = collapse(f?.title ?? '').slice(0, 160);
    const line = Number.parseInt(f?.line, 10);
    if (!SEVERITIES.includes(severity) || !title || !f?.file) {
      dropped.invalid++;
      continue;
    }
    const file = files.get(String(f.file).replace(/^\.?\//, ''));
    if (!file) {
      dropped.unknownFile++;
      continue;
    }
    const filename = String(f.file).replace(/^\.?\//, '');
    if (!evidenceFound(f.evidence, file.text, file.patch)) {
      dropped.noEvidence++;
      continue;
    }
    const category = collapse(f.category || 'bug').toLowerCase().slice(0, 40);
    kept.push({
      id: fingerprint(filename, category, title),
      file: filename,
      line: anchorLine(Number.isFinite(line) ? line : -1, f.evidence, file.text, file.commentable),
      severity,
      confidence: f.confidence === 'confirmed' ? 'confirmed' : 'potential',
      category,
      title,
      problem: String(f.problem ?? '').slice(0, 1500),
      why: String(f.why ?? '').slice(0, 800),
      fix: String(f.fix ?? '').slice(0, 1500),
      suggestion: typeof f.suggestion === 'string' ? f.suggestion.slice(0, 3000) : '',
      evidence: cleanEvidence(f.evidence).slice(0, 600),
      source: 'ai',
    });
  }
  return { kept, dropped };
}

/** Same fingerprint, or same file + category within 3 lines of an existing finding. */
export function isDuplicate(finding, existing) {
  return existing.some(
    (e) =>
      e.id === finding.id ||
      (e.file === finding.file &&
        e.category === finding.category &&
        e.line != null &&
        finding.line != null &&
        Math.abs(e.line - finding.line) <= 3),
  );
}

export function isBlocking(finding, blockingSeverities) {
  return finding.confidence === 'confirmed' && blockingSeverities.includes(finding.severity);
}

export function bySeverity(a, b) {
  return (
    SEVERITIES.indexOf(a.severity) - SEVERITIES.indexOf(b.severity) ||
    (a.confidence === 'confirmed' ? 0 : 1) - (b.confidence === 'confirmed' ? 0 : 1)
  );
}
