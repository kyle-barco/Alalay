// One adapter for any OpenAI-compatible /chat/completions endpoint
// (Gemini, OpenRouter, Groq, GitHub Models, OpenAI, local servers).

export class LlmError extends Error {
  constructor(message, code = 'error') {
    super(message);
    this.code = code;
  }
}

const RETRYABLE = new Set([429, 500, 502, 503, 504]);

export async function chatJson({
  baseUrl,
  model,
  apiKey,
  system,
  user,
  maxTokens,
  reasoningEffort = '',
  fetchImpl = globalThis.fetch,
  sleep = (ms) => new Promise((r) => setTimeout(r, ms)),
  timeoutMs = 180000,
}) {
  if (!apiKey) throw new LlmError('AI_API_KEY secret is not set.');
  const url = `${baseUrl.replace(/\/?$/, '/')}chat/completions`;
  const body = {
    model,
    temperature: 0.1,
    max_tokens: maxTokens,
    response_format: { type: 'json_object' },
    messages: [
      { role: 'system', content: system },
      { role: 'user', content: user },
    ],
    ...(reasoningEffort ? { reasoning_effort: reasoningEffort } : {}),
  };

  let retried = false;
  let droppedFormat = false;
  for (;;) {
    let res;
    try {
      res = await fetchImpl(url, {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${apiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify(body),
        signal: AbortSignal.timeout(timeoutMs),
      });
    } catch (err) {
      throw new LlmError(`AI provider unreachable: ${err.name || 'error'}`);
    }
    const text = await res.text();
    if (res.ok) return parseCompletion(text);

    // Some providers reject response_format; the prompt still asks for JSON.
    if (res.status === 400 && !droppedFormat && /response_format/i.test(text)) {
      droppedFormat = true;
      delete body.response_format;
      continue;
    }
    if (RETRYABLE.has(res.status) && !retried) {
      retried = true;
      const after = Number.parseInt(res.headers.get('retry-after') ?? '', 10);
      await sleep(Math.min(Number.isFinite(after) ? after : 20, 60) * 1000);
      continue;
    }
    const hint =
      res.status === 429
        ? ' (rate limit or daily free quota reached; try again later)'
        : res.status === 401 || res.status === 403
          ? ' (check the AI_API_KEY secret)'
          : res.status === 404
            ? ' (check AI_MODEL and AI_BASE_URL)'
            : '';
    throw new LlmError(`AI provider returned HTTP ${res.status}${hint}.`);
  }
}

export function parseCompletion(text) {
  let data;
  try {
    data = JSON.parse(text);
  } catch {
    throw new LlmError('AI provider returned a non-JSON HTTP body.');
  }
  const choice = data.choices?.[0];
  const content = choice?.message?.content;
  if (choice?.finish_reason === 'length') {
    throw new LlmError(
      'AI output was cut off; raise AI_REVIEW_MAX_OUTPUT_TOKENS or lower AI_REVIEW_MAX_INPUT_CHARS.',
    );
  }
  if (typeof content !== 'string' || !content.trim()) {
    throw new LlmError('AI provider returned an empty answer.');
  }
  return { json: extractJson(content), usage: data.usage ?? null };
}

/** Accepts bare JSON, fenced JSON, or JSON with chatter around it. */
export function extractJson(content) {
  const unfenced = content.replace(/^\s*```(?:json)?\s*|\s*```\s*$/g, '');
  for (const candidate of [unfenced, sliceObject(content)]) {
    if (!candidate) continue;
    try {
      const value = JSON.parse(candidate);
      if (value && typeof value === 'object' && !Array.isArray(value)) return value;
    } catch {
      // try the next candidate
    }
  }
  throw new LlmError('AI answer was not a valid JSON object.', 'invalid_json');
}

function sliceObject(text) {
  const start = text.indexOf('{');
  const end = text.lastIndexOf('}');
  return start >= 0 && end > start ? text.slice(start, end + 1) : null;
}
