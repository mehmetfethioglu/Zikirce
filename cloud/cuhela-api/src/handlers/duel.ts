import { errorResponse, extractAuthHeaders, isValidPlayerId } from '../utils';

const ROOM_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const ROOM_CODE_RE = /^[A-HJ-NP-Z2-9]{6}$/;

function generateRoomCode(): string {
  const bytes = new Uint8Array(6);
  crypto.getRandomValues(bytes);
  let out = '';
  for (let i = 0; i < 6; i++) {
    out += ROOM_ALPHABET[bytes[i] % ROOM_ALPHABET.length];
  }
  return out;
}

function generateDuelSeed(): number {
  const arr = new Uint32Array(1);
  crypto.getRandomValues(arr);
  return (arr[0] & 0x7fffffff) || 270027;
}

function todayUtcDateKey(): string {
  const now = new Date();
  const yy = now.getUTCFullYear().toString().padStart(4, '0');
  const mm = (now.getUTCMonth() + 1).toString().padStart(2, '0');
  const dd = now.getUTCDate().toString().padStart(2, '0');
  return `${yy}-${mm}-${dd}`;
}

export async function handleDuelRoute(
  request: Request,
  env: Env,
  path: string,
): Promise<Response | null> {
  if (!path.startsWith('/v1/duel')) return null;

  if (path === '/v1/duel/create' && request.method === 'POST') {
    const auth = extractAuthHeaders(request);
    if (!auth) {
      return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
    }

    let body: { nickname?: unknown } = {};
    try {
      body = (await request.json()) as { nickname?: unknown };
    } catch {
      // Optional JSON body
    }

    const roomCode = generateRoomCode();
    const seed = generateDuelSeed();
    const dateKey = todayUtcDateKey();
    const stub = env.DUEL_ROOM.getByName(roomCode);

    return await stub.fetch(
      new Request('https://duel.internal/create', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          roomCode,
          dateKey,
          seed,
          playerId: auth.playerId,
          nickname: body.nickname,
        }),
      }),
    );
  }

  const parts = path.slice('/v1/duel/'.length).split('/');
  if (parts.length !== 2) return null;
  const roomCode = parts[0].trim().toUpperCase();
  const action = parts[1];
  if (!ROOM_CODE_RE.test(roomCode)) {
    return errorResponse('INVALID_ROOM_CODE', 'Geçersiz düello oda kodu.', 400);
  }

  const stub = env.DUEL_ROOM.getByName(roomCode);

  if (action === 'join' && request.method === 'POST') {
    const auth = extractAuthHeaders(request);
    if (!auth) {
      return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
    }
    let body: { nickname?: unknown } = {};
    try {
      body = (await request.json()) as { nickname?: unknown };
    } catch {
      // Optional JSON body
    }
    return await stub.fetch(
      new Request('https://duel.internal/join', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          playerId: auth.playerId,
          nickname: body.nickname,
        }),
      }),
    );
  }

  if (action === 'progress' && request.method === 'POST') {
    const auth = extractAuthHeaders(request);
    if (!auth) {
      return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
    }
    let body: Record<string, unknown> = {};
    try {
      body = (await request.json()) as Record<string, unknown>;
    } catch {
      return errorResponse('INVALID_JSON', 'Malformed JSON body', 400);
    }
    return await stub.fetch(
      new Request('https://duel.internal/progress', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          ...body,
          playerId: auth.playerId,
        }),
      }),
    );
  }

  if (action === 'state' && request.method === 'GET') {
    const auth = extractAuthHeaders(request);
    if (!auth) {
      return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
    }
    return await stub.fetch(new Request('https://duel.internal/state', { method: 'GET' }));
  }

  if (action === 'ws' && request.method === 'GET') {
    const url = new URL(request.url);
    const headerAuth = extractAuthHeaders(request);
    const qPlayerId = url.searchParams.get('playerId')?.trim() ?? '';
    const qToken = url.searchParams.get('token')?.trim() ?? '';
    const playerId = headerAuth?.playerId ?? (isValidPlayerId(qPlayerId) && qToken.length >= 16 ? qPlayerId : null);
    if (!playerId) {
      return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
    }
    const headers = new Headers(request.headers);
    headers.set('X-Duel-Player-Id', playerId);
    return await stub.fetch(
      new Request('https://duel.internal/ws', {
        method: 'GET',
        headers,
      }),
    );
  }

  return null;
}
