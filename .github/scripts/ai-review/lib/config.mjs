// Reviewer settings: repo variables arrive as env vars ('' when unset), so
// every value has a default here and nothing else reads process.env.
import { readFileSync } from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const CONFIG_DIR = path.resolve(
  path.dirname(fileURLToPath(import.meta.url)),
  '../../../ai-review',
);

export const SEVERITIES = ['CRITICAL', 'HIGH', 'MEDIUM', 'LOW'];

export function loadConfig(env = process.env) {
  const int = (key, fallback) => {
    const value = Number.parseInt(env[key] ?? '', 10);
    return Number.isFinite(value) && value > 0 ? value : fallback;
  };
  const bool = (key, fallback) =>
    env[key] ? env[key].trim().toLowerCase() === 'true' : fallback;
  const depth = (env.AI_REVIEW_DEPTH || '').trim().toLowerCase();
  return {
    enabled: bool('AI_REVIEW_ENABLED', true),
    required: bool('AI_REVIEW_REQUIRED', true),
    skipDocs: bool('AI_REVIEW_SKIP_DOCS', true),
    autoMerge: bool('AUTO_MERGE_ENABLED', false),
    baseUrl:
      env.AI_BASE_URL ||
      'https://generativelanguage.googleapis.com/v1beta/openai/',
    model: env.AI_MODEL || 'gemini-flash-latest',
    apiKey: env.AI_API_KEY || '',
    reasoningEffort: env.AI_REASONING_EFFORT || '',
    depth: ['light', 'standard', 'deep'].includes(depth) ? depth : 'standard',
    maxInputChars: int('AI_REVIEW_MAX_INPUT_CHARS', 120000),
    maxOutputTokens: int('AI_REVIEW_MAX_OUTPUT_TOKENS', 8192),
    maxComments: int('AI_REVIEW_MAX_COMMENTS', 12),
    blocking: (env.AI_REVIEW_BLOCKING_SEVERITIES || 'CRITICAL,HIGH')
      .split(',')
      .map((s) => s.trim().toUpperCase())
      .filter((s) => SEVERITIES.includes(s)),
  };
}

export function readConfigText(name, dir = CONFIG_DIR) {
  return readFileSync(path.join(dir, name), 'utf8');
}

/** One glob per line; blank lines and `#` comments ignored. */
export function readGlobList(name, dir = CONFIG_DIR) {
  return readConfigText(name, dir)
    .split(/\r?\n/)
    .map((line) => line.replace(/#.*/, '').trim())
    .filter(Boolean);
}

/** `**` crosses folders, `*` and `?` don't. A glob without `/` matches the basename anywhere. */
export function globToRegExp(glob) {
  let re = '';
  for (let i = 0; i < glob.length; i++) {
    const c = glob[i];
    if (c === '*' && glob[i + 1] === '*') {
      i++;
      if (glob[i + 1] === '/') {
        i++;
        re += '(?:.*/)?';
      } else {
        re += '.*';
      }
    } else if (c === '*') {
      re += '[^/]*';
    } else if (c === '?') {
      re += '[^/]';
    } else {
      re += c.replace(/[.+^${}()|[\]\\]/g, '\\$&');
    }
  }
  return new RegExp(`^${re}$`);
}

export function matchesAny(file, globs) {
  const base = file.split('/').pop();
  return globs.some((glob) =>
    globToRegExp(glob).test(glob.includes('/') ? file : base),
  );
}
