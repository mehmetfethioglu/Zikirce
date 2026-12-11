import {
  OAuthProvider,
  OidcVerificationError,
  verifyOidcIdToken,
} from '../auth/oidc';
import {
  generateRecoveryCode,
  getLinkedProviders,
  issueDeviceSession,
  normalizeRecoveryCode,
  verifyExistingOrBindSession,
  verifyPlayerSession,
} from '../auth/session';
import { checkRateLimit, rateLimitResponse } from '../rate_limit';
import {
  errorResponse,
  extractAuthHeaders,
  extractClientIp,
  jsonResponse,
  logInfo,
  sanitizeNickname,
  sha256Hex,
} from '../utils';

interface SyncRow {
  player_id: string;
  token_hash: string;
  nickname: string;
  progress_json: string;
  updated_at: number;
}

function isPlainObject(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

async function ensureSyncRecordForAuth(
  env: Env,
  playerId: string,
  tokenHash: string,
  body: Record<string, unknown>,
): Promise<SyncRow | Response> {
  const existing = await env.DB.prepare(
    'SELECT player_id, token_hash, nickname, progress_json, updated_at FROM player_sync WHERE player_id = ?',
  )
    .bind(playerId)
    .first<SyncRow>();

  if (existing) {
    const authorized = await verifyPlayerSession(
      env.DB,
      playerId,
      tokenHash,
      existing.token_hash,
    );
    if (!authorized) {
      return errorResponse('FORBIDDEN', 'Invalid player token', 403);
    }
    return existing;
  }

  if (
    typeof body.updatedAt !== 'number' ||
    !Number.isFinite(body.updatedAt) ||
    body.updatedAt < 0 ||
    !isPlainObject(body.progress)
  ) {
    return errorResponse(
      'INVALID_BODY',
      'progress object and updatedAt are required for first-time sync',
      400,
    );
  }

  const nickname = sanitizeNickname(body.nickname);
  const progressJson = JSON.stringify(body.progress);
  const updatedAt = Math.trunc(body.updatedAt);
  const nowMs = Date.now();

  await env.DB.prepare(
    `INSERT INTO player_sync (player_id, token_hash, nickname, progress_json, updated_at, created_at)
     VALUES (?, ?, ?, ?, ?, ?)`,
  )
    .bind(playerId, tokenHash, nickname, progressJson, updatedAt, nowMs)
    .run();

  return {
    player_id: playerId,
    token_hash: tokenHash,
    nickname,
    progress_json: progressJson,
    updated_at: updatedAt,
  };
}

export async function handleGetAuthStatus(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const tokenHash = await sha256Hex(auth.token);
  const syncRow = await env.DB.prepare(
    'SELECT token_hash FROM player_sync WHERE player_id = ?',
  )
    .bind(auth.playerId)
    .first<{ token_hash: string }>();

  if (!syncRow) {
    return jsonResponse({ linkedProviders: [], hasRecoveryCode: false });
  }

  const authorized = await verifyPlayerSession(
    env.DB,
    auth.playerId,
    tokenHash,
    syncRow.token_hash,
  );
  if (!authorized) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  const [linkedProviders, codeRow] = await Promise.all([
    getLinkedProviders(env.DB, auth.playerId),
    env.DB.prepare('SELECT 1 AS ok FROM player_recovery_codes WHERE player_id = ?')
      .bind(auth.playerId)
      .first<{ ok: number }>(),
  ]);

  return jsonResponse({
    linkedProviders,
    hasRecoveryCode: codeRow !== null,
  });
}

export async function handleOAuthLinkOrRestore(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  let body: Record<string, unknown>;
  try {
    const parsed = await request.json();
    if (!isPlainObject(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const rawProvider = body.provider;
  const rawToken = body.idToken;
  if (
    (rawProvider !== 'google' && rawProvider !== 'apple') ||
    typeof rawToken !== 'string' ||
    rawToken.trim().length < 20
  ) {
    return errorResponse('INVALID_BODY', 'provider (google|apple) and idToken are required', 400);
  }
  const provider: OAuthProvider = rawProvider;

  let claims;
  try {
    claims = await verifyOidcIdToken(provider, rawToken.trim(), env);
  } catch (err) {
    if (err instanceof OidcVerificationError) {
      return errorResponse(err.code, err.message, err.status);
    }
    throw err;
  }

  const existingLink = await env.DB.prepare(
    'SELECT player_id, email_hint FROM player_auth_links WHERE provider = ? AND provider_sub = ?',
  )
    .bind(claims.provider, claims.sub)
    .first<{ player_id: string; email_hint: string | null }>();

  if (existingLink) {
    const targetPlayerId = existingLink.player_id;
    const syncRow = await env.DB.prepare(
      'SELECT player_id, token_hash, nickname, progress_json, updated_at FROM player_sync WHERE player_id = ?',
    )
      .bind(targetPlayerId)
      .first<SyncRow>();

    if (!syncRow) {
      return errorResponse('SYNC_NOT_FOUND', 'Linked backup record was not found', 404);
    }

    const secretToken = await issueDeviceSession(env.DB, targetPlayerId);
    const linkedProviders = await getLinkedProviders(env.DB, targetPlayerId);
    logInfo('oauth_account_restored', { provider: claims.provider, playerId: targetPlayerId });

    return jsonResponse({
      status: 'restored',
      playerId: targetPlayerId,
      secretToken,
      nickname: syncRow.nickname,
      updatedAt: syncRow.updated_at,
      progress: JSON.parse(syncRow.progress_json) as Record<string, unknown>,
      provider: claims.provider,
      emailHint: claims.emailHint ?? existingLink.email_hint,
      linkedProviders,
    });
  }

  const tokenHash = await sha256Hex(auth.token);
  const ensured = await ensureSyncRecordForAuth(env, auth.playerId, tokenHash, body);
  if (ensured instanceof Response) {
    return ensured;
  }

  const nowMs = Date.now();
  await env.DB.prepare(
    `INSERT INTO player_auth_links (provider, provider_sub, player_id, email_hint, linked_at)
     VALUES (?, ?, ?, ?, ?)`,
  )
    .bind(claims.provider, claims.sub, auth.playerId, claims.emailHint, nowMs)
    .run();

  const linkedProviders = await getLinkedProviders(env.DB, auth.playerId);
  logInfo('oauth_account_linked', { provider: claims.provider, playerId: auth.playerId });

  return jsonResponse({
    status: 'linked',
    playerId: auth.playerId,
    nickname: ensured.nickname,
    updatedAt: ensured.updated_at,
    provider: claims.provider,
    emailHint: claims.emailHint,
    linkedProviders,
  });
}

export async function handleUnlinkProvider(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  let body: Record<string, unknown>;
  try {
    const parsed = await request.json();
    if (!isPlainObject(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const provider = body.provider;
  if (provider !== 'google' && provider !== 'apple') {
    return errorResponse('INVALID_BODY', 'provider (google|apple) is required', 400);
  }

  const tokenHash = await sha256Hex(auth.token);
  const authorized = await verifyPlayerSession(env.DB, auth.playerId, tokenHash);
  if (!authorized) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  await env.DB.prepare(
    'DELETE FROM player_auth_links WHERE player_id = ? AND provider = ?',
  )
    .bind(auth.playerId, provider)
    .run();

  const linkedProviders = await getLinkedProviders(env.DB, auth.playerId);
  logInfo('oauth_account_unlinked', { provider, playerId: auth.playerId });
  return jsonResponse({ status: 'unlinked', linkedProviders });
}

export async function handleGenerateRecoveryCode(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  let body: Record<string, unknown> = {};
  const rawText = await request.text();
  if (rawText.trim().length > 0) {
    try {
      const parsed = JSON.parse(rawText);
      if (!isPlainObject(parsed)) {
        return errorResponse('INVALID_BODY', 'JSON object expected', 400);
      }
      body = parsed;
    } catch (err) {
      return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
    }
  }

  const tokenHash = await sha256Hex(auth.token);
  const ensured = await ensureSyncRecordForAuth(env, auth.playerId, tokenHash, body);
  if (ensured instanceof Response) {
    return ensured;
  }

  const recoveryCode = generateRecoveryCode();
  const codeHash = await sha256Hex(recoveryCode);
  const nowMs = Date.now();

  await env.DB.prepare(
    `INSERT INTO player_recovery_codes (code_hash, player_id, created_at)
     VALUES (?, ?, ?)
     ON CONFLICT(player_id) DO UPDATE SET
       code_hash = excluded.code_hash,
       created_at = excluded.created_at`,
  )
    .bind(codeHash, auth.playerId, nowMs)
    .run();

  logInfo('recovery_code_generated', { playerId: auth.playerId });
  return jsonResponse({ recoveryCode, createdAt: nowMs });
}

export async function handleRestoreWithRecoveryCode(
  request: Request,
  env: Env,
): Promise<Response> {
  const rl = await checkRateLimit(env.DB, {
    key: `restore:${extractClientIp(request)}`,
    limit: 10,
    windowMs: 900_000,
  });
  if (!rl.allowed) {
    return rateLimitResponse(rl.retryAfterSec);
  }

  let body: Record<string, unknown>;
  try {
    const parsed = await request.json();
    if (!isPlainObject(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const rawCode = typeof body.recoveryCode === 'string' ? body.recoveryCode : '';
  const normalized = normalizeRecoveryCode(rawCode);
  if (!normalized) {
    return errorResponse('INVALID_CODE', 'Geçersiz kurtarma kodu biçimi', 400);
  }

  const codeHash = await sha256Hex(normalized);
  const codeRow = await env.DB.prepare(
    'SELECT player_id FROM player_recovery_codes WHERE code_hash = ?',
  )
    .bind(codeHash)
    .first<{ player_id: string }>();

  if (!codeRow) {
    return errorResponse('INVALID_CODE', 'Kurtarma kodu bulunamadı', 404);
  }

  const syncRow = await env.DB.prepare(
    'SELECT player_id, token_hash, nickname, progress_json, updated_at FROM player_sync WHERE player_id = ?',
  )
    .bind(codeRow.player_id)
    .first<SyncRow>();

  if (!syncRow) {
    return errorResponse('SYNC_NOT_FOUND', 'Kurtarma koduna bağlı yedek bulunamadı', 404);
  }

  const secretToken = await issueDeviceSession(env.DB, syncRow.player_id);
  const linkedProviders = await getLinkedProviders(env.DB, syncRow.player_id);
  logInfo('recovery_code_restored', { playerId: syncRow.player_id });

  return jsonResponse({
    status: 'restored',
    playerId: syncRow.player_id,
    secretToken,
    nickname: syncRow.nickname,
    updatedAt: syncRow.updated_at,
    progress: JSON.parse(syncRow.progress_json) as Record<string, unknown>,
    linkedProviders,
  });
}

export async function handleDeleteAccount(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const rl = await checkRateLimit(env.DB, {
    key: `delete:${extractClientIp(request)}`,
    limit: 5,
    windowMs: 300_000,
  });
  if (!rl.allowed) {
    return rateLimitResponse(rl.retryAfterSec);
  }

  const tokenHash = await sha256Hex(auth.token);
  const authorized = await verifyExistingOrBindSession(env.DB, auth.playerId, tokenHash);
  if (!authorized) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  await env.DB.batch([
    env.DB.prepare('DELETE FROM player_auth_links WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM player_recovery_codes WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM player_sessions WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM player_entitlements WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM weekly_league_tiers WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM weekly_league_members WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM study_group_members WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM study_groups WHERE owner_player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM daily_leaderboard WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM player_push_tokens WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM app_events WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM app_crashes WHERE player_id = ?').bind(auth.playerId),
    env.DB.prepare('DELETE FROM player_sync WHERE player_id = ?').bind(auth.playerId),
  ]);

  logInfo('account_deleted', { playerId: auth.playerId });
  return jsonResponse({ status: 'deleted' });
}
