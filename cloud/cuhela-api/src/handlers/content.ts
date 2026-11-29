import { CORS_HEADERS, errorResponse, logInfo } from '../utils';

const CORPUS_FILE_RE = /^risale_corpus_v\d+\.json\.gz$/;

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
