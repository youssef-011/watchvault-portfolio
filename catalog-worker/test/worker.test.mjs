import test from 'node:test';
import assert from 'node:assert/strict';
import { createCatalogWorker } from '../src/worker.mjs';

const base = 'https://catalog.example.test';
const web = 'https://watchvault.example.test';
const secret = 'fixture-secret-not-a-real-token';

function setup(fetchUpstream, settings = {}) {
  const stored = new Map();
  const jobs = [];
  const calls = [];
  const allow = { limit: async () => ({ success: true }) };
  const env = {
    TMDB_READ_TOKEN: secret, WEB_ORIGINS: web, CACHE_CATALOG: 'true',
    CATALOG_LIMIT: allow, UPSTREAM_LIMIT: allow, ...settings,
  };
  const worker = createCatalogWorker({
    timeoutMs: 20,
    fetchUpstream: async (url, options) => {
      calls.push({ url, options });
      return fetchUpstream?.(url, options) ?? Response.json({ results: [] });
    },
    edgeCache: () => ({
      match: async ({ url }) => stored.get(url)?.clone(),
      put: async ({ url }, response) => stored.set(url, response.clone()),
    }),
  });
  return {
    calls,
    stored,
    request: async (path, options) => {
      const response = await worker.fetch(new Request(base + path, options), env,
        { waitUntil: promise => jobs.push(promise) });
      await Promise.all(jobs.splice(0));
      return response;
    },
  };
}

test('serves all WatchVault routes and sends the credential only to TMDB', async () => {
  const fixture = setup();
  const supported = [
    '/trending/all/week', '/movie/popular', '/tv/popular', '/movie/top_rated',
    '/tv/top_rated', '/movie/upcoming', '/search/multi?query=alien',
    '/genre/movie/list', '/genre/tv/list', '/discover/movie?with_genres=18&page=2',
    '/discover/tv?with_genres=18', '/movie/99', '/tv/99',
  ];
  for (const path of supported) {
    const result = await fixture.request('/v1' + path, { headers: { Origin: web } });
    assert.equal(result.status, 200, path);
    assert.equal(result.headers.get('access-control-allow-origin'), web);
    assert.ok(!(await result.text()).includes(secret));
  }
  for (const { url, options } of fixture.calls) {
    assert.equal(url.origin, 'https://api.themoviedb.org');
    assert.equal(options.headers.Authorization, 'Bearer ' + secret);
    assert.equal(options.redirect, 'manual');
  }
  assert.equal(fixture.calls.at(-1).url.searchParams.get('append_to_response'),
    'credits,videos,similar,recommendations');
});

test('rejects unsupported hosts, paths, methods and parameters before upstream', async () => {
  const fixture = setup();
  for (const path of [
    '/v1/movie/1?api_key=x', '/v1/movie/0', '/v1/tv/-5', '/v1/person/1',
    '/v1/movie/1?append_to_response=account_states', '/v1/https://example.org',
    '/v1/movie/popular?page=501', '/v1/movie/popular?page=1&page=2',
    '/v1/movie/popular?language=fr', '/v1/discover/tv?with_genres=18,20',
    '/v1/discover/movie?with_genres=18&sort_by=vote_count.desc',
    '/v1/search/multi?query=x', '/v1/search/multi?query=alien&include_adult=true',
    '/v1/search/multi?query=' + 'a'.repeat(121),
  ]) assert.equal((await fixture.request(path)).status, 400, path);
  assert.equal((await fixture.request('/v1/movie/1', { method: 'POST' })).status, 405);
  assert.equal((await fixture.request('/v1/movie/1', { headers: { Origin: 'https://other.test' } })).status, 403);
  assert.equal(fixture.calls.length, 0);
});

test('preflight permits only supported browser origins and clean GET requests', async () => {
  const fixture = setup();
  const headers = { Origin: web, 'Access-Control-Request-Method': 'GET' };
  assert.equal((await fixture.request('/v1/movie/1', { method: 'OPTIONS', headers })).status, 204);
  const rejected = { ...headers, 'Access-Control-Request-Headers': 'authorization' };
  assert.equal((await fixture.request('/v1/movie/1', { method: 'OPTIONS', headers: rejected })).status, 400);
  assert.equal(fixture.calls.length, 0);
});

test('applies caller and upstream limits and fails safely for incomplete bindings', async () => {
  const deny = { limit: async () => ({ success: false }) };
  for (const binding of ['CATALOG_LIMIT', 'UPSTREAM_LIMIT']) {
    const fixture = setup(undefined, { [binding]: deny });
    const response = await fixture.request('/v1/movie/1');
    assert.equal(response.status, 429);
    assert.equal(response.headers.get('retry-after'), '60');
    assert.equal(fixture.calls.length, 0);
  }
  assert.equal((await setup(undefined, { TMDB_READ_TOKEN: '' }).request('/v1/movie/1')).status, 503);
});

test('normalizes upstream failures and bounds the timeout', async () => {
  const redirect = setup(() => Response.redirect('https://example.com'));
  assert.equal((await redirect.request('/v1/movie/1')).status, 502);
  assert.equal(redirect.calls.length, 1);
  for (const [upstream, expected] of [[404, 404], [429, 429], [401, 502], [503, 502]]) {
    const fixture = setup(() => new Response(secret, { status: upstream }));
    const response = await fixture.request('/v1/movie/1');
    assert.equal(response.status, expected);
    assert.ok(!(await response.text()).includes(secret));
    assert.equal(fixture.stored.size, 0);
  }
  const fixture = setup((_, { signal }) => new Promise((_, reject) => {
    signal.addEventListener('abort', () => reject(signal.reason), { once: true });
    // Keep the Node test loop active until the unref'ed timeout signal fires.
    setTimeout(() => reject(new Error('timeout signal failed')), 80);
  }));
  assert.equal((await fixture.request('/v1/movie/1')).status, 504);
});

test('uses canonical cache keys without caching searches or browser headers', async () => {
  const fixture = setup();
  await fixture.request('/v1/movie/popular?page=1', { headers: { Origin: web } });
  const native = await fixture.request('/v1/movie/popular?language=en-US');
  assert.equal(native.headers.has('access-control-allow-origin'), false);
  assert.equal(fixture.calls.length, 1);
  await fixture.request('/v1/search/multi?query=alien');
  await fixture.request('/v1/search/multi?query=alien');
  assert.equal(fixture.calls.length, 3);
  assert.equal(fixture.stored.size, 1);
  const disabled = setup(undefined, { CACHE_CATALOG: 'false' });
  await disabled.request('/v1/movie/2');
  await disabled.request('/v1/movie/2');
  assert.equal(disabled.calls.length, 2);
});

test('rejects echoed credentials, invalid data and oversized responses', async () => {
  for (const body of [JSON.stringify({ value: secret }), 'bad json', 'x'.repeat(2_000_001)]) {
    const fixture = setup(() => new Response(body));
    const response = await fixture.request('/v1/movie/1');
    assert.equal(response.status, 502);
    assert.ok(!(await response.text()).includes(secret));
    assert.equal(fixture.stored.size, 0);
  }
});
