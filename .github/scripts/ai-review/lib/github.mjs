// Minimal GitHub REST + GraphQL client. Never logs headers or the token.

export class GitHubError extends Error {
  constructor(status, message) {
    super(`GitHub API ${status}: ${message}`);
    this.status = status;
  }
}

export class GitHub {
  constructor({
    token,
    apiUrl = 'https://api.github.com',
    fetchImpl = globalThis.fetch,
    sleep = (ms) => new Promise((r) => setTimeout(r, ms)),
  }) {
    if (!token) throw new Error('GITHUB_TOKEN is not set');
    this.token = token;
    this.apiUrl = apiUrl;
    this.fetch = fetchImpl;
    this.sleep = sleep;
  }

  async request(method, path, body) {
    for (let attempt = 0; ; attempt++) {
      const res = await this.fetch(`${this.apiUrl}${path}`, {
        method,
        headers: {
          Authorization: `Bearer ${this.token}`,
          Accept: 'application/vnd.github+json',
          'X-GitHub-Api-Version': '2022-11-28',
          'User-Agent': 'ai-pr-reviewer',
          ...(body ? { 'Content-Type': 'application/json' } : {}),
        },
        body: body ? JSON.stringify(body) : undefined,
      });
      if (res.status === 204) return null;
      const text = await res.text();
      const data = text ? safeJson(text) : null;
      if (res.ok) return data;
      const message = (data && data.message) || text.slice(0, 200);
      const retryable =
        res.status >= 500 || (res.status === 403 && /rate limit/i.test(message));
      if (retryable && attempt === 0) {
        await this.sleep(10000);
        continue;
      }
      throw new GitHubError(res.status, message);
    }
  }

  /** Follows `page=` until a short page. `key` picks the array out of wrapped responses. */
  async paginate(path, key) {
    const items = [];
    const sep = path.includes('?') ? '&' : '?';
    for (let page = 1; page <= 30; page++) {
      const data = await this.request('GET', `${path}${sep}per_page=100&page=${page}`);
      const batch = key ? data[key] : data;
      items.push(...batch);
      if (batch.length < 100) break;
    }
    return items;
  }

  async graphql(query, variables) {
    const data = await this.request('POST', '/graphql', { query, variables });
    if (data.errors?.length) throw new GitHubError(200, data.errors[0].message);
    return data.data;
  }
}

function safeJson(text) {
  try {
    return JSON.parse(text);
  } catch {
    return null;
  }
}
