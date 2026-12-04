const DEFAULT_ALLOWED_HOST_SUFFIXES = [
  'bytepluses.com',
  'bytepluses.com.cn',
  '18comic.vip',
  '18comic.org',
  'jmcomic.me',
  'jmcomic-go.com',
  'cdnaspa.vip',
  'cdnaspa.club',
  'cdnplaystation6.vip',
  'cdnplaystation6.cc',
  'cdngwc.net',
  'cdngwc.club',
  'cdnutc.cc',
  'cdnutc.club',
  'cdnutc.me',
  'cdnbtd.cc',
  'jmapiproxy.cc',
  'jmapiproxy1.cc',
  'jmapiproxy2.cc',
  'jmapiproxy3.cc',
  'jmdanjonproxy.vip',
  'jmdanjonproxy.xyz',
];

const FORWARDED_RESPONSE_HEADERS = [
  'content-type',
  'content-range',
  'accept-ranges',
  'cache-control',
  'etag',
  'last-modified',
];

function allowedOrigins(env) {
  return (env.ALLOWED_ORIGINS || env.ALLOWED_ORIGIN || '*')
    .split(',')
    .map((value) => value.trim())
    .filter(Boolean);
}

function corsHeaders(request, env) {
  const origins = allowedOrigins(env);
  const requestOrigin = request.headers.get('Origin') || '';
  const allowOrigin = origins.includes('*')
    ? requestOrigin || '*'
    : origins.includes(requestOrigin) ||
        requestOrigin.startsWith('http://localhost:') ||
        requestOrigin.startsWith('http://127.0.0.1:')
      ? requestOrigin
      : origins[0] || '*';
  return {
    'Access-Control-Allow-Origin': allowOrigin,
    'Access-Control-Allow-Methods': 'GET, HEAD, POST, OPTIONS',
    'Access-Control-Allow-Credentials': 'true',
    'Access-Control-Allow-Headers':
      'Accept, Authorization, Content-Type, Range, Token, Tokenparam, X-Requested-With, X-JM-Session',
    'Access-Control-Expose-Headers':
      'Content-Length, Content-Range, Accept-Ranges, X-JM-Set-Session',
    Vary: 'Origin',
  };
}

function isAllowedHost(hostname, env) {
  const host = hostname.toLowerCase();
  if (
    host === 'localhost' ||
    host === '127.0.0.1' ||
    host === '::1' ||
    host.startsWith('10.') ||
    host.startsWith('192.168.') ||
    /^172\.(1[6-9]|2\d|3[0-1])\./.test(host)
  ) {
    return false;
  }
  const extra = (env.ALLOWED_HOSTS || '')
    .split(',')
    .map((value) => value.trim().toLowerCase())
    .filter(Boolean);
  const suffixes = [...DEFAULT_ALLOWED_HOST_SUFFIXES, ...extra];
  return suffixes.some(
    (suffix) => host === suffix || host.endsWith(`.${suffix}`),
  );
}

function jsonError(request, env, status, message) {
  return new Response(JSON.stringify({error: message}), {
    status,
    headers: {
      ...corsHeaders(request, env),
      'Content-Type': 'application/json; charset=utf-8',
    },
  });
}

function responseHeaders(response, request, env) {
  const headers = new Headers();
  for (const [key, value] of response.headers.entries()) {
    if (FORWARDED_RESPONSE_HEADERS.includes(key.toLowerCase())) {
      headers.set(key, value);
    }
  }
  const setCookie = response.headers.get('set-cookie') || '';
  const avs = setCookie.match(/(?:^|,\s*)AVS=([^;,\s]+)/i);
  if (avs) headers.set('X-JM-Set-Session', avs[1]);
  for (const [key, value] of Object.entries(corsHeaders(request, env))) {
    headers.set(key, value);
  }
  return headers;
}

async function proxy(request, env) {
  const requestUrl = new URL(request.url);
  if (request.method === 'OPTIONS') {
    return new Response(null, {status: 204, headers: corsHeaders(request, env)});
  }
  const rawTarget = requestUrl.searchParams.get('url');
  if (!rawTarget) return jsonError(request, env, 400, 'missing url parameter');
  let target;
  try {
    target = new URL(rawTarget);
  } catch {
    return jsonError(request, env, 400, 'invalid target url');
  }
  if (target.protocol !== 'https:' || !isAllowedHost(target.hostname, env)) {
    return jsonError(request, env, 403, 'target host is not allowed');
  }

  const headers = new Headers();
  for (const [key, value] of request.headers.entries()) {
    const lower = key.toLowerCase();
    if (
      lower === 'host' ||
      lower === 'origin' ||
      lower === 'referer' ||
      lower.startsWith('cf-') ||
      lower.startsWith('x-forwarded-') ||
      lower === 'x-jm-session'
    ) {
      continue;
    }
    headers.set(key, value);
  }
  const session = request.headers.get('X-JM-Session');
  if (session) headers.set('Cookie', `AVS=${session}`);

  const init = {
    method: request.method,
    headers,
    // Never let an allowed upstream redirect the relay to a different host
    // while forwarding Authorization or session headers.
    redirect: 'manual',
  };
  if (request.method !== 'GET' && request.method !== 'HEAD') {
    init.body = request.body;
  }
  const upstream = await fetch(target, init);
  if (upstream.status >= 300 && upstream.status < 400) {
    return jsonError(request, env, 502, 'upstream redirect is not allowed');
  }
  return new Response(upstream.body, {
    status: upstream.status,
    statusText: upstream.statusText,
    headers: responseHeaders(upstream, request, env),
  });
}

export default {
  async fetch(request, env) {
    try {
      return await proxy(request, env);
    } catch (error) {
      return jsonError(
        request,
        env,
        502,
        error instanceof Error ? error.message : 'upstream request failed',
      );
    }
  },
};
