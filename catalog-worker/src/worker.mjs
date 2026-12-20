const detailsAppend = 'credits,videos,similar,recommendations';
const collections = new Set([
  '/trending/all/week', '/movie/popular', '/tv/popular',
  '/movie/top_rated', '/tv/top_rated', '/movie/upcoming',
]);
const positiveId = /^[1-9][0-9]{0,9}$/;
const maxPayload = 2_000_000;

function catalogRequest(url) {
  const path = url.pathname.replace(/^\/v1(?=\/)/, '');
  if (path === url.pathname || url.search.length > 750) return null;

  const query = url.searchParams;
  const keys = [...query.keys()];
  if (new Set(keys).size !== keys.length) return null;
  if (query.has('language') && query.get('language') !== 'en-US') return null;

  const upstream = new URL('https://api.themoviedb.org/3' + path);
  const params = upstream.searchParams;
  params.set('language', 'en-US');
  const supported = new Set(['language']);
  let ttl = 300;

  function readPage() {
    supported.add('page');
    const page = query.get('page') ?? '1';
    if (!/^[1-9][0-9]{0,2}$/.test(page) || Number(page) > 500) return false;
    if (page !== '1') params.set('page', page);
    return true;
  }

  if (collections.has(path)) {
    if (!readPage()) return null;
  } else if (path === '/search/multi') {
    supported.add('query');
    supported.add('include_adult');
    const title = query.get('query')?.trim();
    if (!title || title.length < 2 || title.length > 120 ||
        /[\u0000-\u001f\u007f]/.test(title) ||
        (query.has('include_adult') && query.get('include_adult') !== 'false') ||
        !readPage()) return null;
    params.set('query', title);
    params.set('include_adult', 'false');
    ttl = 0; // User-entered search text stays out of the shared cache.
  } else if (/^\/genre\/(movie|tv)\/list$/.test(path)) {
    ttl = 3600;
  } else if (/^\/discover\/(movie|tv)$/.test(path)) {
    for (const key of ['with_genres', 'include_adult', 'sort_by']) supported.add(key);
    const genre = query.get('with_genres');
    if (!genre || !positiveId.test(genre) ||
        (query.has('include_adult') && query.get('include_adult') !== 'false') ||
        (query.has('sort_by') && query.get('sort_by') !== 'popularity.desc') ||
        !readPage()) return null;
    params.set('with_genres', genre);
    params.set('include_adult', 'false');
    params.set('sort_by', 'popularity.desc');
  } else if (/^\/(movie|tv)\/[1-9][0-9]{0,9}$/.test(path)) {
    supported.add('append_to_response');
    if (query.has('append_to_response') && query.get('append_to_response') !== detailsAppend) return null;
    params.set('append_to_response', detailsAppend);
  } else {
    return null;
  }

  if (keys.some(key => !supported.has(key))) return null;
  return { upstream, ttl };
}

function publicHeaders(origin) {
  const headers = new Headers({
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
    'X-Content-Type-Options': 'nosniff',
    'Vary': 'Origin',
  });
  if (origin) headers.set('Access-Control-Allow-Origin', origin);
  return headers;
}

function errorResponse(status, code, origin) {
  const headers = publicHeaders(origin);
  if (status === 429) headers.set('Retry-After', '60');
  if (status === 405) headers.set('Allow', 'GET, OPTIONS');
  return new Response(JSON.stringify({ error: code }), { status, headers });
}

async function boundedBody(response) {
  const reader = response.body?.getReader();
  if (!reader) throw new Error('Missing response body');
  const chunks = [];
  let size = 0;
  try {
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.byteLength;
      if (size > maxPayload) {
        await reader.cancel();
        throw new Error('Response too large');
      }
      chunks.push(value);
    }
  } finally {
    reader.releaseLock();
  }
  const bytes = new Uint8Array(size);
  let offset = 0;
  for (const chunk of chunks) {
    bytes.set(chunk, offset);
    offset += chunk.byteLength;
  }
  return bytes;
}

export function createCatalogWorker({
  fetchUpstream = fetch,
  edgeCache = () => globalThis.caches?.default,
  timeoutMs = 6000,
} = {}) {
  return {
    async fetch(request, env, ctx) {
      const origin = request.headers.get('Origin');
      const origins = (env.WEB_ORIGINS ?? '').split(',').map(value => value.trim());
      if (origin && !origins.includes(origin)) return errorResponse(403, 'origin_denied');
      const route = catalogRequest(new URL(request.url));
      if (!['GET', 'OPTIONS'].includes(request.method)) return errorResponse(405, 'method_denied', origin);
      if (!route) return errorResponse(400, 'invalid_catalog_request', origin);
      if (request.method === 'OPTIONS') {
        if (!origin || request.headers.get('Access-Control-Request-Method') !== 'GET' ||
            request.headers.get('Access-Control-Request-Headers')?.trim()) {
          return errorResponse(400, 'invalid_preflight', origin);
        }
        const headers = publicHeaders(origin);
        headers.set('Access-Control-Allow-Methods', 'GET, OPTIONS');
        headers.set('Access-Control-Max-Age', '600');
        headers.set('Vary', 'Origin, Access-Control-Request-Method, Access-Control-Request-Headers');
        return new Response(null, { status: 204, headers });
      }
      if (!env.TMDB_READ_TOKEN || !env.CATALOG_LIMIT || !env.UPSTREAM_LIMIT) {
        return errorResponse(503, 'catalog_unavailable', origin);
      }

      const cache = route.ttl && env.CACHE_CATALOG === 'true' ? edgeCache() : undefined;
      const cacheKey = new Request(new URL('/_catalog-cache' + route.upstream.pathname + route.upstream.search, request.url));
      try {
        const ip = request.headers.get('CF-Connecting-IP') || 'unknown';
        if (!(await env.CATALOG_LIMIT.limit({ key: ip })).success) {
          return errorResponse(429, 'rate_limited', origin);
        }
        const hit = await cache?.match(cacheKey).catch(() => undefined);
        if (hit) return new Response(hit.body, { headers: publicHeaders(origin) });
        if (!(await env.UPSTREAM_LIMIT.limit({ key: 'catalog' })).success) {
          return errorResponse(429, 'rate_limited', origin);
        }

        const signal = AbortSignal.timeout(timeoutMs);
        const upstream = await fetchUpstream(route.upstream, {
          headers: { Authorization: 'Bearer ' + env.TMDB_READ_TOKEN, Accept: 'application/json' },
          // Inspect the status without following redirects or forwarding the bearer.
          redirect: 'manual',
          signal,
        });
        if (!upstream.ok) {
          const statuses = { 404: [404, 'not_found'], 429: [429, 'rate_limited'] };
          const [status, code] = statuses[upstream.status] ?? [502, 'catalog_unavailable'];
          return errorResponse(status, code, origin);
        }

        const bytes = await boundedBody(upstream);
        const text = new TextDecoder().decode(bytes);
        const json = JSON.parse(text);
        if (!json || typeof json !== 'object' || Array.isArray(json) ||
            text.includes(env.TMDB_READ_TOKEN) ||
            JSON.stringify(json).includes(env.TMDB_READ_TOKEN)) {
          return errorResponse(502, 'catalog_unavailable', origin);
        }
        const response = new Response(bytes, { headers: publicHeaders(origin) });
        if (cache) {
          const shared = new Response(bytes, { headers: {
            'Content-Type': 'application/json',
            'Cache-Control': 'public, max-age=' + route.ttl,
          } });
          ctx.waitUntil(cache.put(cacheKey, shared).catch(() => undefined));
        }
        return response;
      } catch (error) {
        const timedOut = error?.name === 'TimeoutError' || error?.name === 'AbortError';
        return errorResponse(timedOut ? 504 : 502, 'catalog_unavailable', origin);
      }
    },
  };
}

export default createCatalogWorker();
