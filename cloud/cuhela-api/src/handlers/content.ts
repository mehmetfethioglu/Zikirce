import { CORS_HEADERS, errorResponse, logInfo } from '../utils';

const CORPUS_FILE_RE = /^risale_corpus_v\d+\.json\.gz$/;
const AUDIO_ID_RE = /^[a-z0-9_]+_[0-9a-f]{8}$/;
const AUDIO_BUNDLE_KEY = 'cuhela_audio_v1.bin';
const AUDIO_INDEX_KEY = 'cuhela_audio_v1.idx.json';

let cachedAudioIndex: Record<string, [number, number]> | null = null;

async function loadAudioIndex(
  bucket: R2Bucket,
): Promise<Record<string, [number, number]> | null> {
  if (cachedAudioIndex) return cachedAudioIndex;
  const obj = await bucket.get(AUDIO_INDEX_KEY);
  if (!obj) return null;
  const parsed = (await obj.json()) as {
    c?: Record<string, [number, number]>;
  };
  if (parsed.c) {
    cachedAudioIndex = parsed.c;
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

  const idx = await loadAudioIndex(env.CONTENT_BUCKET);
  const entry = idx?.[`${kind}/${audioId}`];
  if (!entry) {
    return errorResponse('NOT_FOUND', 'Audio clip not found', 404);
  }

  const [offset, length] = entry;
  const etag = `"audio-v1-${kind}-${audioId}"`;
  if (ifNoneMatch && ifNoneMatch === etag) {
    return new Response(null, {
      status: 304,
      headers: { ...CORS_HEADERS, ETag: etag },
    });
  }

  const obj = await env.CONTENT_BUCKET.get(AUDIO_BUNDLE_KEY, {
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
  ctx.waitUntil(cache.put(cacheKey, response.clone()));
  return response;
}
