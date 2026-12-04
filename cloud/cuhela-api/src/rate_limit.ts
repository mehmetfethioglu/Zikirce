import { errorResponse, logError } from './utils';

export interface RateLimitOptions {
  key: string;
  limit: number;
  windowMs: number;
  nowMs?: number;
}

export interface RateLimitResult {
  allowed: boolean;
  retryAfterSec: number;
}

export async function checkRateLimit(
  db: D1Database,
  opts: RateLimitOptions,
): Promise<RateLimitResult> {
  const nowMs = opts.nowMs ?? Date.now();
  try {
    await db
      .prepare(
        `INSERT INTO rate_limits (bucket_key, count, window_start)
         VALUES (?, 1, ?)
         ON CONFLICT(bucket_key) DO UPDATE SET
           count = CASE
             WHEN ? - rate_limits.window_start >= ? THEN 1
             ELSE rate_limits.count + 1
           END,
           window_start = CASE
             WHEN ? - rate_limits.window_start >= ? THEN ?
             ELSE rate_limits.window_start
           END`,
      )
      .bind(
        opts.key,
        nowMs,
        nowMs,
        opts.windowMs,
        nowMs,
        opts.windowMs,
        nowMs,
      )
      .run();

    const row = await db
      .prepare('SELECT count, window_start FROM rate_limits WHERE bucket_key = ?')
      .bind(opts.key)
      .first<{ count: number; window_start: number }>();

    if (!row) {
      return { allowed: true, retryAfterSec: 0 };
    }

    const count = Number(row.count);
    const windowStart = Number(row.window_start);
    if (count > opts.limit) {
      const remainingMs = Math.max(1000, windowStart + opts.windowMs - nowMs);
      return {
        allowed: false,
        retryAfterSec: Math.ceil(remainingMs / 1000),
      };
    }

    return { allowed: true, retryAfterSec: 0 };
  } catch (error) {
    logError('rate_limit_check_failed', error, { key: opts.key });
    return { allowed: true, retryAfterSec: 0 };
  }
}

export function rateLimitResponse(retryAfterSec: number): Response {
  const resp = errorResponse(
    'TOO_MANY_REQUESTS',
    'Çok fazla istek gönderildi. Lütfen biraz sonra tekrar deneyin.',
    429,
  );
  const headers = new Headers(resp.headers);
  headers.set('Retry-After', String(Math.max(1, retryAfterSec)));
  return new Response(resp.body, { status: 429, headers });
}
