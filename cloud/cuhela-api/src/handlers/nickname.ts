import { verifyExistingOrBindSession } from '../auth/session';
import { checkRateLimit, rateLimitResponse } from '../rate_limit';
import {
  errorResponse,
  extractAuthHeaders,
  jsonResponse,
  logInfo,
  sanitizeNickname,
  sha256Hex,
} from '../utils';

interface ClaimNicknameBody {
  nickname?: unknown;
}

export async function isNicknameTakenByOther(
  db: D1Database,
  nickname: string,
  playerId: string,
): Promise<boolean> {
  const clean = sanitizeNickname(nickname);
  const inSync = await db
    .prepare(
      `SELECT 1 AS hit
       FROM player_sync
       WHERE LOWER(TRIM(nickname)) = LOWER(TRIM(?))
         AND player_id != ?
       LIMIT 1`,
    )
    .bind(clean, playerId)
    .first<{ hit: number }>();
  if (inSync) return true;

  const inBoard = await db
    .prepare(
      `SELECT 1 AS hit
       FROM daily_leaderboard
       WHERE LOWER(TRIM(nickname)) = LOWER(TRIM(?))
         AND player_id != ?
       LIMIT 1`,
    )
    .bind(clean, playerId)
    .first<{ hit: number }>();
  return inBoard !== null;
}

export async function resolveUniqueNickname(
  db: D1Database,
  desiredRaw: unknown,
  playerId: string,
): Promise<string> {
  const desired = sanitizeNickname(desiredRaw);
  const taken = await isNicknameTakenByOther(db, desired, playerId);
  if (!taken) return desired;

  const existing = await db
    .prepare('SELECT nickname FROM player_sync WHERE player_id = ?')
    .bind(playerId)
    .first<{ nickname: string }>();
  if (existing && existing.nickname.trim().length >= 2) {
    const ownTaken = await isNicknameTakenByOther(db, existing.nickname, playerId);
    if (!ownTaken) return existing.nickname;
  }

  const suffix = `_${playerId.slice(-4).toUpperCase()}`;
  const stemMax = 24 - suffix.length;
  const stem = desired.length > stemMax ? desired.slice(0, stemMax).trimEnd() : desired;
  return `${stem || 'Okur'}${suffix}`;
}

export async function handleClaimNickname(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const rl = await checkRateLimit(env.DB, {
    key: `nick:${auth.playerId}`,
    limit: 10,
    windowMs: 60_000,
  });
  if (!rl.allowed) {
    return rateLimitResponse(rl.retryAfterSec);
  }

  let body: ClaimNicknameBody;
  try {
    body = (await request.json()) as ClaimNicknameBody;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const raw = typeof body.nickname === 'string' ? body.nickname.trim() : '';
  if (raw.length < 2) {
    return errorResponse('INVALID_NICKNAME', 'Oyuncu adı en az 2 karakter olmalıdır.', 400);
  }

  const clean = sanitizeNickname(raw);
  if (clean.length < 2) {
    return errorResponse('INVALID_NICKNAME', 'Oyuncu adı en az 2 karakter olmalıdır.', 400);
  }

  const tokenHash = await sha256Hex(auth.token);
  const authorized = await verifyExistingOrBindSession(
    env.DB,
    auth.playerId,
    tokenHash,
    { bindIfUnclaimed: true },
  );
  if (!authorized) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  const taken = await isNicknameTakenByOther(env.DB, clean, auth.playerId);
  if (taken) {
    return errorResponse(
      'NICKNAME_TAKEN',
      'Bu kullanıcı adı başka bir oyuncu tarafından kullanılıyor.',
      409,
    );
  }

  const nowMs = Date.now();
  await env.DB.batch([
    env.DB.prepare(
      'UPDATE player_sync SET nickname = ?, updated_at = ? WHERE player_id = ?',
    ).bind(clean, nowMs, auth.playerId),
    env.DB.prepare(
      'UPDATE daily_leaderboard SET nickname = ? WHERE player_id = ?',
    ).bind(clean, auth.playerId),
  ]);

  logInfo('nickname_claimed', { playerId: auth.playerId, nickname: clean });
  return jsonResponse({ status: 'ok', nickname: clean });
}
