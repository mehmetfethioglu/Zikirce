const MAX_ENTRIES = 250;

interface CacheEntry {
  payload: Record<string, unknown>;
  expiresAt: number;
}

const memoryCache = new Map<string, CacheEntry>();

export function getCachedJson(
  key: string,
  nowMs = Date.now(),
): Record<string, unknown> | null {
  const entry = memoryCache.get(key);
  if (!entry) return null;
  if (entry.expiresAt <= nowMs) {
    memoryCache.delete(key);
    return null;
  }
  // Refresh LRU recency
  memoryCache.delete(key);
  memoryCache.set(key, entry);
  return entry.payload;
}

export function setCachedJson(
  key: string,
  payload: Record<string, unknown>,
  ttlMs: number,
  nowMs = Date.now(),
): void {
  if (ttlMs <= 0) return;
  if (memoryCache.has(key)) {
    memoryCache.delete(key);
  }
  while (memoryCache.size >= MAX_ENTRIES) {
    const oldestKey = memoryCache.keys().next().value;
    if (oldestKey === undefined) break;
    memoryCache.delete(oldestKey);
  }
  memoryCache.set(key, {
    payload,
    expiresAt: nowMs + ttlMs,
  });
}

export function invalidateCacheByPrefix(prefix: string): void {
  for (const key of memoryCache.keys()) {
    if (key.startsWith(prefix)) {
      memoryCache.delete(key);
    }
  }
}

export function clearAllCache(): void {
  memoryCache.clear();
}

function getDefaultEdgeCache(): Cache | null {
  if (typeof caches !== 'undefined' && 'default' in caches) {
    return (caches as unknown as { default: Cache }).default;
  }
  return null;
}

export async function tryEdgeCacheMatch(request: Request): Promise<Response | null> {
  try {
    const cache = getDefaultEdgeCache();
    if (!cache || request.method !== 'GET') return null;
    const hit = await cache.match(request);
    return hit ?? null;
  } catch {
    return null;
  }
}

export function tryEdgeCachePut(
  request: Request,
  response: Response,
  ctx?: ExecutionContext,
): void {
  try {
    const cache = getDefaultEdgeCache();
    if (!cache || request.method !== 'GET' || !response.ok) return;
    const op = cache.put(request, response.clone()).catch(() => {});
    if (ctx && typeof ctx.waitUntil === 'function') {
      ctx.waitUntil(op);
    }
  } catch {
    // Edge Cache is optional in non-Worker environments.
  }
}

export function tryEdgeCacheDelete(
  urls: string[],
  ctx?: ExecutionContext,
): void {
  try {
    const cache = getDefaultEdgeCache();
    if (!cache || urls.length === 0) return;
    const op = Promise.all(
      urls.map((u) => cache.delete(new Request(u, { method: 'GET' })).catch(() => false)),
    ).then(() => {});
    if (ctx && typeof ctx.waitUntil === 'function') {
      ctx.waitUntil(op);
    }
  } catch {
    // Edge Cache is optional in non-Worker environments.
  }
}
