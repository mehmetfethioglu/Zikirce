export const CORS_HEADERS: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, PUT, POST, DELETE, OPTIONS',
  'Access-Control-Allow-Headers':
    'Content-Type, X-Cuhela-Player-Id, X-Cuhela-Token, X-Lugat-Player-Id, X-Lugat-Token, If-None-Match',
  'Access-Control-Max-Age': '86400',
};

const DATE_KEY_RE = /^\d{4}-\d{2}-\d{2}$/;
const PLAYER_ID_RE = /^[a-zA-Z0-9_-]{8,64}$/;
const encoder = new TextEncoder();

export function jsonResponse(
  data: unknown,
  status = 200,
  extraHeaders: Record<string, string> = {},
): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      'Content-Type': 'application/json; charset=utf-8',
      ...CORS_HEADERS,
      ...extraHeaders,
    },
  });
}

export function errorResponse(
  code: string,
  message: string,
  status = 400,
): Response {
  return jsonResponse({ error: { code, message } }, status);
}

export async function sha256Hex(input: string): Promise<string> {
  const bytes = encoder.encode(input);
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return Array.from(new Uint8Array(digest))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

export function timingSafeEqualHex(a: string, b: string): boolean {
  const bufA = encoder.encode(a);
  const bufB = encoder.encode(b);
  if (bufA.byteLength !== bufB.byteLength) return false;
  return crypto.subtle.timingSafeEqual(bufA, bufB);
}

export function sanitizeNickname(raw: unknown): string {
  if (typeof raw !== 'string') return 'Okur';
  const cleaned = raw.replace(/[\u0000-\u001F\u007F]/g, '').trim();
  if (!cleaned) return 'Okur';
  return cleaned.length > 24 ? cleaned.slice(0, 24) : cleaned;
}

export function isValidDateKey(raw: string): boolean {
  return DATE_KEY_RE.test(raw);
}

export function isDateKeyWithinWindow(
  dateKey: string,
  nowMs = Date.now(),
  maxDeltaDays = 1,
): boolean {
  if (!isValidDateKey(dateKey)) return false;
  const [y, m, d] = dateKey.split('-').map(Number);
  const targetDayMs = Date.UTC(y, m - 1, d);
  const parsed = new Date(targetDayMs);
  if (
    parsed.getUTCFullYear() !== y ||
    parsed.getUTCMonth() !== m - 1 ||
    parsed.getUTCDate() !== d
  ) {
    return false;
  }
  const now = new Date(nowMs);
  const todayUtcMs = Date.UTC(
    now.getUTCFullYear(),
    now.getUTCMonth(),
    now.getUTCDate(),
  );
  return Math.abs(targetDayMs - todayUtcMs) <= maxDeltaDays * 86400000;
}

export async function toPublicPlayerId(playerId: string): Promise<string> {
  const digest = await sha256Hex(`cuhela_pub_v1:${playerId}`);
  return `pub_${digest.slice(0, 12)}`;
}

export function extractClientIp(request: Request): string {
  const cfIp = request.headers.get('CF-Connecting-IP')?.trim();
  if (cfIp) return cfIp;
  const forwarded = request.headers.get('X-Forwarded-For')?.split(',')[0]?.trim();
  if (forwarded) return forwarded;
  return 'unknown';
}

export function isValidPlayerId(raw: string): boolean {
  return PLAYER_ID_RE.test(raw);
}

export function extractAuthHeaders(request: Request): {
  playerId: string;
  token: string;
} | null {
  const playerId =
    request.headers.get('X-Cuhela-Player-Id')?.trim() ??
    request.headers.get('X-Lugat-Player-Id')?.trim() ??
    '';
  const token =
    request.headers.get('X-Cuhela-Token')?.trim() ??
    request.headers.get('X-Lugat-Token')?.trim() ??
    '';
  if (!isValidPlayerId(playerId) || token.length < 16 || token.length > 128) {
    return null;
  }
  return { playerId, token };
}

export function logInfo(event: string, fields: Record<string, unknown> = {}): void {
  console.log(JSON.stringify({ level: 'info', event, ...fields }));
}

export function logError(
  event: string,
  error: unknown,
  fields: Record<string, unknown> = {},
): void {
  console.error(
    JSON.stringify({
      level: 'error',
      event,
      error: error instanceof Error ? error.message : String(error),
      ...fields,
    }),
  );
}
