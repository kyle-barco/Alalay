// Renders inline comments and the single summary comment, and stores review
// state in a hidden marker inside that summary so re-reviews can pick it up.
import { SEVERITIES } from './config.mjs';
import { isBlocking, redact } from './findings.mjs';

export const SUMMARY_MARKER = '<!-- ai-review-summary -->';
const STATE_RE = /<!-- ai-review-state:([A-Za-z0-9+/=]+) -->/;
const ICON = { CRITICAL: '🔴', HIGH: '🟠', MEDIUM: '🟡', LOW: '🔵' };

export function findingMarker(id) {
  return `<!-- ai-review-finding:${id} -->`;
}

export function parseState(body) {
  const m = STATE_RE.exec(body ?? '');
  if (!m) return null;
  try {
    const state = JSON.parse(Buffer.from(m[1], 'base64').toString('utf8'));
    return Array.isArray(state.findings) ? state : null;
  } catch {
    return null;
  }
}

export function encodeState(state) {
  return `<!-- ai-review-state:${Buffer.from(JSON.stringify(state)).toString('base64')} -->`;
}

const fence = (code) => {
  const ticks = code.includes('```') ? '````' : '```';
  return `${ticks}suggestion\n${code.replace(/\n$/, '')}\n${ticks}`;
};

export function renderInline(f) {
  const kind = f.confidence === 'confirmed' ? 'Confirmed' : 'Potential risk (not verified)';
  const parts = [
    `**${ICON[f.severity]} [${f.severity}] ${f.title}**`,
    `_${kind} · ${f.category}_`,
    f.problem && `**What's wrong:** ${f.problem}`,
    f.why && `**Why it matters:** ${f.why}`,
    f.fix && `**Suggested fix:** ${f.fix}`,
    f.suggestion && fence(f.suggestion),
    findingMarker(f.id),
  ];
  return redact(parts.filter(Boolean).join('\n\n'));
}

const where = (f) => (f.line ? `\`${f.file}:${f.line}\`` : `\`${f.file}\``);

function listFinding(f, isNew, links) {
  const link = links[f.id] ? ` · [comment](${links[f.id]})` : '';
  const kind = f.confidence === 'confirmed' ? 'confirmed' : 'potential';
  return `- ${ICON[f.severity]} **[${f.severity}]** ${where(f)} ${f.title} _(${kind}${isNew ? ', new' : ''})_${link}`;
}

/**
 * ctx: { result: 'pass'|'fail'|'error'|'skipped', headSha, model, depth,
 *   scopeNote, open, newIds:Set, resolved, reviewed, skipped, aiSummary,
 *   error, blocking, links, dropped, state }
 */
export function renderSummary(ctx) {
  const open = ctx.open ?? [];
  const blockingOpen = open.filter((f) => isBlocking(f, ctx.blocking));
  const resultLine = {
    pass: '✅ No blocking issues',
    fail: '❌ Changes requested',
    error: '⚠️ AI review could not complete',
    skipped: '⏭️ Skipped',
  }[ctx.result];

  const lines = ['## 🤖 AI Code Review', '', `**Result:** ${resultLine}`];
  const meta = [`Commit \`${ctx.headSha.slice(0, 7)}\``];
  if (ctx.model) meta.push(`model \`${ctx.model}\``, `depth ${ctx.depth}`);
  if (ctx.scopeNote) meta.push(ctx.scopeNote);
  lines.push(`<sub>${meta.join(' · ')}</sub>`, '');

  if (ctx.error) lines.push(`> ${ctx.error}`, '');

  if (ctx.result !== 'skipped') {
    lines.push('| Severity | Open | New this push |', '|---|---|---|');
    for (const s of SEVERITIES) {
      const ofSev = open.filter((f) => f.severity === s);
      const fresh = ofSev.filter((f) => ctx.newIds?.has(f.id));
      lines.push(`| ${ICON[s]} ${s[0]}${s.slice(1).toLowerCase()} | ${ofSev.length} | ${fresh.length} |`);
    }
    lines.push('', `**Resolved this push:** ${ctx.resolved?.length ?? 0}`, '');
  }

  if (open.length) {
    lines.push('### Open findings', ...open.map((f) => listFinding(f, ctx.newIds?.has(f.id), ctx.links ?? {})), '');
  }
  if (ctx.resolved?.length) {
    lines.push(
      '<details><summary>Resolved this push</summary>',
      '',
      ...ctx.resolved.map((f) => `- ✅ ${where(f)} ${f.title}`),
      '</details>',
      '',
    );
  }
  if (ctx.aiSummary) lines.push('### Main risks', ctx.aiSummary.slice(0, 1500), '');

  if (ctx.reviewed?.length || ctx.skipped?.length) {
    lines.push('<details><summary>Files</summary>', '');
    if (ctx.reviewed?.length) lines.push(`**Reviewed this run (${ctx.reviewed.length}):** ${ctx.reviewed.map((f) => `\`${f}\``).join(', ')}`, '');
    if (ctx.skipped?.length) lines.push('**Not reviewed:**', ...ctx.skipped.map((s) => `- \`${s.filename}\`: ${s.reason}`), '');
    if (ctx.dropped) {
      const d = ctx.dropped;
      const n = d.invalid + d.unknownFile + d.noEvidence;
      if (n) lines.push(`_${n} model finding(s) discarded: ${d.noEvidence} without verifiable evidence, ${d.unknownFile} on files outside the diff, ${d.invalid} malformed._`, '');
    }
    lines.push('</details>', '');
  }

  const recommendation =
    ctx.result === 'error'
      ? 'Rerun the AI Review workflow, or have a maintainer review and merge manually.'
      : blockingOpen.length
        ? `Fix the ${blockingOpen.length} blocking finding(s) (confirmed ${ctx.blocking.join('/')}) before merging. If one is a false positive, explain in its thread and a maintainer can merge manually.`
        : open.length
          ? 'No blocking issues. Consider the remaining findings; they do not block auto-merge.'
          : 'No issues found in the reviewed changes.';
  lines.push(`**Recommendation:** ${recommendation}`);
  lines.push(`**Safe to merge (AI review only):** ${ctx.result === 'pass' || ctx.result === 'skipped' ? 'Yes' : 'No'}`, '');
  lines.push(
    '<sub>AI review can be wrong. "Potential" findings are unverified and never block; CI checks still decide whether the code builds and tests pass.</sub>',
    SUMMARY_MARKER,
    encodeState(ctx.state),
  );
  return redact(lines.join('\n'));
}
