import { CORS_HEADERS, errorResponse, logInfo } from '../utils';

const CORPUS_FILE_RE = /^risale_corpus_v\d+\.json\.gz$/;
const AUDIO_ID_RE = /^[a-z0-9_]+_[0-9a-f]{8}$/;
const AUDIO_BUNDLE_KEY_V1 = 'cuhela_audio_v1.bin';
const AUDIO_INDEX_KEY_V1 = 'cuhela_audio_v1.idx.json';
const AUDIO_INDEX_KEY_V2 = 'cuhela_audio_v2.idx.json';
const AUDIO_INDEX_CACHE_URL = 'https://cuhela-internal.cache/audio-index-v2';

interface NormalizedAudioIndex {
  version: number;
  parts: string[];
  clips: Record<string, [number, number, number]>;
}

let cachedAudioIndex: NormalizedAudioIndex | null = null;

export function resetAudioIndexCacheForTest(): void {
  cachedAudioIndex = null;
}

function getEdgeCache(): Cache | null {
  return typeof caches !== 'undefined'
    ? (caches as unknown as { default?: Cache }).default ?? null
    : null;
}

function normalizeAudioIndex(raw: unknown): NormalizedAudioIndex | null {
  if (!raw || typeof raw !== 'object') return null;
  const parsed = raw as {
    v?: unknown;
    p?: unknown;
    c?: Record<string, unknown>;
  };
  if (!parsed.c || typeof parsed.c !== 'object') return null;

  const parts =
    Array.isArray(parsed.p) && parsed.p.length > 0
      ? parsed.p.map((x) => String(x))
      : [AUDIO_BUNDLE_KEY_V1];
  const version = typeof parsed.v === 'number' ? parsed.v : 1;
  const clips: Record<string, [number, number, number]> = {};
  for (const [k, val] of Object.entries(parsed.c)) {
    if (!Array.isArray(val)) continue;
    if (val.length >= 3) {
      clips[k] = [Number(val[0]), Number(val[1]), Number(val[2])];
    } else if (val.length === 2) {
      clips[k] = [0, Number(val[0]), Number(val[1])];
    }
  }
  return { version, parts, clips };
}

async function loadAudioIndex(
  bucket: R2Bucket,
  ctx: ExecutionContext,
): Promise<NormalizedAudioIndex | null> {
  if (cachedAudioIndex) return cachedAudioIndex;

  const cache = getEdgeCache();
  const idxCacheReq = new Request(AUDIO_INDEX_CACHE_URL, { method: 'GET' });
  if (cache) {
    const cached = await cache.match(idxCacheReq);
    if (cached) {
      const normalized = normalizeAudioIndex(await cached.json());
      if (normalized) {
        cachedAudioIndex = normalized;
        return cachedAudioIndex;
      }
    }
  }

  const obj =
    (await bucket.get(AUDIO_INDEX_KEY_V2)) ??
    (await bucket.get(AUDIO_INDEX_KEY_V1));
  if (!obj) return null;

  const rawText = await obj.text();
  const normalized = normalizeAudioIndex(JSON.parse(rawText));
  if (!normalized) return null;

  cachedAudioIndex = normalized;
  if (cache) {
    ctx.waitUntil(
      cache.put(
        idxCacheReq,
        new Response(rawText, {
          status: 200,
          headers: {
            'Content-Type': 'application/json; charset=utf-8',
            'Cache-Control': 'public, max-age=86400',
          },
        }),
      ),
    );
  }
  return cachedAudioIndex;
}

async function serveR2Cached(
  request: Request,
  bucket: R2Bucket,
  ctx: ExecutionContext,
  objectKey: string,
  contentType: string,
  cacheControl: string,
): Promise<Response> {
  const cache = caches.default;
  const cacheKey = new Request(request.url, { method: 'GET' });
  const ifNoneMatch = request.headers.get('If-None-Match');

  const cached = await cache.match(cacheKey);
  if (cached) {
    const cachedEtag = cached.headers.get('ETag');
    if (ifNoneMatch && cachedEtag && ifNoneMatch === cachedEtag) {
      return new Response(null, { status: 304, headers: CORS_HEADERS });
    }
    return cached;
  }

  const obj = await bucket.get(objectKey);
  if (!obj) {
    return errorResponse('NOT_FOUND', `Object '${objectKey}' not found`, 404);
  }

  const etag = obj.httpEtag;
  if (ifNoneMatch && etag && ifNoneMatch === etag) {
    return new Response(null, {
      status: 304,
      headers: { ...CORS_HEADERS, ETag: etag },
    });
  }

  const headers = new Headers({
    ...CORS_HEADERS,
    'Content-Type': contentType,
    'Cache-Control': cacheControl,
  });
  if (etag) headers.set('ETag', etag);

  const response = new Response(obj.body, { status: 200, headers });
  ctx.waitUntil(cache.put(cacheKey, response.clone()));
  logInfo('r2_cache_fill', { objectKey, size: obj.size });
  return response;
}

export async function handleManifest(
  request: Request,
  env: Env,
  ctx: ExecutionContext,
): Promise<Response> {
  return serveR2Cached(
    request,
    env.CONTENT_BUCKET,
    ctx,
    'manifest.json',
    'application/json; charset=utf-8',
    'public, max-age=3600, stale-while-revalidate=86400',
  );
}

export async function handleCorpusFile(
  request: Request,
  env: Env,
  ctx: ExecutionContext,
  fileName: string,
): Promise<Response> {
  if (!CORPUS_FILE_RE.test(fileName)) {
    return errorResponse('INVALID_FILE', 'Invalid corpus archive name', 400);
  }
  return serveR2Cached(
    request,
    env.CONTENT_BUCKET,
    ctx,
    fileName,
    'application/gzip',
    'public, max-age=86400, immutable',
  );
}

export async function handleAudioClip(
  request: Request,
  env: Env,
  ctx: ExecutionContext,
  kind: string,
  rawFileName: string,
): Promise<Response> {
  if ((kind !== 'w' && kind !== 'm') || !rawFileName.endsWith('.m4a')) {
    return errorResponse('INVALID_FILE', 'Invalid audio clip path', 400);
  }
  const audioId = rawFileName.slice(0, -4);
  if (!AUDIO_ID_RE.test(audioId)) {
    return errorResponse('INVALID_FILE', 'Invalid audio clip id', 400);
  }

  const cache = getEdgeCache();
  const cacheKey = new Request(request.url, { method: 'GET' });
  const ifNoneMatch = request.headers.get('If-None-Match');
  const cached = cache ? await cache.match(cacheKey) : undefined;
  if (cached) {
    const cachedEtag = cached.headers.get('ETag');
    if (ifNoneMatch && cachedEtag && ifNoneMatch === cachedEtag) {
      return new Response(null, { status: 304, headers: CORS_HEADERS });
    }
    return cached;
  }

  const idx = await loadAudioIndex(env.CONTENT_BUCKET, ctx);
  const entry = idx?.clips[`${kind}/${audioId}`];
  if (!entry || !idx) {
    return errorResponse('NOT_FOUND', 'Audio clip not found', 404);
  }

  const [partIdx, offset, length] = entry;
  const partKey = idx.parts[partIdx];
  if (!partKey || length <= 0) {
    return errorResponse('NOT_FOUND', 'Audio shard missing', 404);
  }
  const etag = `"audio-v${idx.version}-${kind}-${audioId}"`;
  if (ifNoneMatch && ifNoneMatch === etag) {
    return new Response(null, {
      status: 304,
      headers: { ...CORS_HEADERS, ETag: etag },
    });
  }

  const obj = await env.CONTENT_BUCKET.get(partKey, {
    range: { offset, length },
  });
  if (!obj) {
    return errorResponse('NOT_FOUND', 'Audio bundle missing', 404);
  }

  const headers = new Headers({
    ...CORS_HEADERS,
    'Content-Type': 'audio/mp4',
    'Content-Length': String(length),
    'Cache-Control': 'public, max-age=31536000, immutable',
    ETag: etag,
  });
  const response = new Response(obj.body, { status: 200, headers });
  if (cache) {
    ctx.waitUntil(cache.put(cacheKey, response.clone()));
  }
  return response;
}
