import { verifyPlayerSession } from '../auth/session';
import { resolveUniqueNickname } from './nickname';
import {
  errorResponse,
  extractAuthHeaders,
  jsonResponse,
  logInfo,
  sha256Hex,
} from '../utils';

interface SyncRow {
  token_hash: string;
  nickname: string;
  progress_json: string;
  updated_at: number;
}

interface PutSyncBody {
  nickname?: unknown;
  updatedAt?: unknown;
  progress?: unknown;
}

export async function handlePutSync(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const maxBytes = Number.parseInt(env.MAX_SYNC_BYTES || '65536', 10) || 65536;
  const contentLen = Number.parseInt(request.headers.get('Content-Length') || '0', 10);
  if (contentLen > maxBytes) {
    return errorResponse('PAYLOAD_TOO_LARGE', 'Sync payload exceeds byte limit', 413);
  }

  const rawText = await request.text();
  if (new TextEncoder().encode(rawText).byteLength > maxBytes) {
    return errorResponse('PAYLOAD_TOO_LARGE', 'Sync payload exceeds byte limit', 413);
  }

  let parsed: PutSyncBody;
  try {
    parsed = JSON.parse(rawText) as PutSyncBody;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  if (
    typeof parsed.updatedAt !== 'number' ||
    !Number.isFinite(parsed.updatedAt) ||
    parsed.updatedAt < 0 ||
    typeof parsed.progress !== 'object' ||
    parsed.progress === null ||
    Array.isArray(parsed.progress)
  ) {
    return errorResponse('INVALID_BODY', 'updatedAt and progress object are required', 400);
  }

  const tokenHash = await sha256Hex(auth.token);
  const existing = await env.DB.prepare(
    'SELECT token_hash, nickname, progress_json, updated_at FROM player_sync WHERE player_id = ?',
  )
    .bind(auth.playerId)
    .first<SyncRow>();

  if (
    existing &&
    !(await verifyPlayerSession(env.DB, auth.playerId, tokenHash, existing.token_hash))
  ) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  const clientUpdatedAt = Math.trunc(parsed.updatedAt);
  if (existing && existing.updated_at > clientUpdatedAt) {
    return jsonResponse({
      status: 'cloud_newer',
      updatedAt: existing.updated_at,
      nickname: existing.nickname,
      progress: JSON.parse(existing.progress_json) as Record<string, unknown>,
    });
  }

  const nickname = await resolveUniqueNickname(env.DB, parsed.nickname, auth.playerId);
  const progressJson = JSON.stringify(parsed.progress);
  const nowMs = Date.now();

  await env.DB.prepare(
    `INSERT INTO player_sync (player_id, token_hash, nickname, progress_json, updated_at, created_at)
     VALUES (?, ?, ?, ?, ?, ?)
     ON CONFLICT(player_id) DO UPDATE SET
       nickname = excluded.nickname,
       progress_json = excluded.progress_json,
       updated_at = excluded.updated_at`,
  )
    .bind(auth.playerId, tokenHash, nickname, progressJson, clientUpdatedAt, nowMs)
    .run();

  logInfo('player_sync_saved', { playerId: auth.playerId, updatedAt: clientUpdatedAt });
  return jsonResponse({ status: 'synced', updatedAt: clientUpdatedAt, nickname });
}

export async function handleGetSync(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const tokenHash = await sha256Hex(auth.token);
  const existing = await env.DB.prepare(
    'SELECT token_hash, nickname, progress_json, updated_at FROM player_sync WHERE player_id = ?',
  )
    .bind(auth.playerId)
    .first<SyncRow>();

  if (!existing) {
    return jsonResponse({ status: 'empty' });
  }
  if (!(await verifyPlayerSession(env.DB, auth.playerId, tokenHash, existing.token_hash))) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  return jsonResponse({
    status: 'ok',
    updatedAt: existing.updated_at,
    nickname: existing.nickname,
    progress: JSON.parse(existing.progress_json) as Record<string, unknown>,
  });
}
