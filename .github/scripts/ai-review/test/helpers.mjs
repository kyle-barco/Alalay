// In-memory GitHub stand-in: routes are [method, pathRegExp, handler(body, match)].
export function fakeGitHub(routes) {
  const calls = [];
  const find = (method, path) => {
    for (const [m, re, handler] of routes) {
      const match = m === method ? re.exec(path) : null;
      if (match) return { handler, match };
    }
    throw new Error(`fakeGitHub: no route for ${method} ${path}`);
  };
  const gh = {
    calls,
    async request(method, path, body) {
      const clean = path.split('?')[0];
      calls.push({ method, path: clean, body });
      const { handler, match } = find(method, clean);
      return typeof handler === 'function' ? handler(body, match) : handler;
    },
    async paginate(path, key) {
      const data = await gh.request('GET', path);
      return key ? data[key] : data;
    },
    async graphql(query, variables) {
      calls.push({ method: 'GRAPHQL', path: query.includes('mutation') ? 'resolve' : 'threads', body: variables });
      const { handler } = find('GRAPHQL', query.includes('mutation') ? 'resolve' : 'threads');
      return typeof handler === 'function' ? handler(variables) : handler;
    },
    called: (method, re) => calls.filter((c) => c.method === method && re.test(c.path)),
  };
  return gh;
}

export const patchFor = (text) => {
  const lines = text.split('\n');
  return [`@@ -0,0 +1,${lines.length} @@`, ...lines.map((l) => `+${l}`)].join('\n');
};

// Built at runtime so no secret-shaped literal sits in the repo.
export const FAKE_GOOGLE_KEY = `AIza${'Sy'}${'A'.repeat(33)}`;
