import { verifyExistingOrBindSession } from '../auth/session';
import { checkRateLimit, rateLimitResponse } from '../rate_limit';
import {
  errorResponse,
  extractAuthHeaders,
  isValidDateKey,
  jsonResponse,
  logInfo,
  sanitizeNickname,
  sha256Hex,
  toPublicPlayerId,
} from '../utils';
import { isoWeekRange } from './league';
import { resolveUniqueNickname } from './nickname';

const MAX_GROUP_MEMBERS = 30;
const MAX_GROUPS_PER_PLAYER = 5;
const CODE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const GROUP_CODE_RE = /^[A-Z0-9]{4,12}$/;

function generateGroupCode(): string {
  const bytes = new Uint8Array(6);
  crypto.getRandomValues(bytes);
  let code = '';
  for (let i = 0; i < 6; i++) {
    code += CODE_ALPHABET[bytes[i] % CODE_ALPHABET.length];
  }
  return code;
}

function sanitizeGroupName(raw: unknown): string {
  if (typeof raw !== 'string') return '';
  const cleaned = raw.replace(/[\u0000-\u001F\u007F]/g, '').trim();
  return cleaned.length > 32 ? cleaned.slice(0, 32) : cleaned;
}

async function resolvePlayerNickname(
  db: D1Database,
  rawNickname: unknown,
  playerId: string,
): Promise<string> {
  const syncRow = await db
    .prepare('SELECT nickname FROM player_sync WHERE player_id = ?')
    .bind(playerId)
    .first<{ nickname: string }>();
  if (syncRow?.nickname?.trim()) return syncRow.nickname.trim();
  return resolveUniqueNickname(db, sanitizeNickname(rawNickname), playerId);
}

export async function handleCreateGroup(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const rl = await checkRateLimit(env.DB, {
    key: `group_create:${auth.playerId}`,
    limit: 5,
    windowMs: 3600_000,
  });
  if (!rl.allowed) return rateLimitResponse(rl.retryAfterSec);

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

  let body: { name?: unknown; nickname?: unknown };
  try {
    const parsed = await request.json();
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed as { name?: unknown; nickname?: unknown };
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const name = sanitizeGroupName(body.name);
  if (name.length < 2) {
    return errorResponse('INVALID_GROUP_NAME', 'Halka adı en az 2 karakter olmalıdır.', 400);
  }

  const countRow = await env.DB.prepare(
    'SELECT COUNT(*) AS cnt FROM study_group_members WHERE player_id = ?',
  )
    .bind(auth.playerId)
    .first<{ cnt: number }>();
  if (Number(countRow?.cnt ?? 0) >= MAX_GROUPS_PER_PLAYER) {
    return errorResponse(
      'GROUP_LIMIT_REACHED',
      `En fazla ${MAX_GROUPS_PER_PLAYER} halkaya üye olabilirsin.`,
      400,
    );
  }

  let groupCode = '';
  for (let attempt = 0; attempt < 5; attempt++) {
    const candidate = generateGroupCode();
    const exists = await env.DB.prepare(
      'SELECT 1 AS hit FROM study_groups WHERE group_code = ?',
    )
      .bind(candidate)
      .first<{ hit: number }>();
    if (!exists) {
      groupCode = candidate;
      break;
    }
  }
  if (!groupCode) {
    return errorResponse('INTERNAL_ERROR', 'Grup kodu üretilemedi', 500);
  }

  const nickname = await resolvePlayerNickname(env.DB, body.nickname, auth.playerId);
  const nowMs = Date.now();
  await env.DB.batch([
    env.DB.prepare(
      'INSERT INTO study_groups (group_code, name, owner_player_id, created_at) VALUES (?, ?, ?, ?)',
    ).bind(groupCode, name, auth.playerId, nowMs),
    env.DB.prepare(
      'INSERT INTO study_group_members (group_code, player_id, nickname, joined_at) VALUES (?, ?, ?, ?)',
    ).bind(groupCode, auth.playerId, nickname, nowMs),
  ]);

  logInfo('study_group_created', { groupCode, owner: auth.playerId });
  return jsonResponse({ status: 'created', groupCode, name });
}

export async function handleJoinGroup(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const rl = await checkRateLimit(env.DB, {
    key: `group_join:${auth.playerId}`,
    limit: 15,
    windowMs: 600_000,
  });
  if (!rl.allowed) return rateLimitResponse(rl.retryAfterSec);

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

  let body: { groupCode?: unknown; nickname?: unknown };
  try {
    const parsed = await request.json();
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed as { groupCode?: unknown; nickname?: unknown };
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const groupCode =
    typeof body.groupCode === 'string'
      ? body.groupCode.trim().toUpperCase().replace(/[^A-Z0-9]/g, '')
      : '';
  if (!GROUP_CODE_RE.test(groupCode)) {
    return errorResponse('INVALID_GROUP_CODE', 'Geçersiz halka kodu.', 400);
  }

  const groupRow = await env.DB.prepare(
    'SELECT group_code, name FROM study_groups WHERE group_code = ?',
  )
    .bind(groupCode)
    .first<{ group_code: string; name: string }>();
  if (!groupRow) {
    return errorResponse('GROUP_NOT_FOUND', 'Bu koda ait ders halkası bulunamadı.', 404);
  }

  const alreadyMember = await env.DB.prepare(
    'SELECT 1 AS hit FROM study_group_members WHERE group_code = ? AND player_id = ?',
  )
    .bind(groupCode, auth.playerId)
    .first<{ hit: number }>();

  if (!alreadyMember) {
    const [memberCountRow, myGroupCountRow] = await Promise.all([
      env.DB.prepare(
        'SELECT COUNT(*) AS cnt FROM study_group_members WHERE group_code = ?',
      )
        .bind(groupCode)
        .first<{ cnt: number }>(),
      env.DB.prepare(
        'SELECT COUNT(*) AS cnt FROM study_group_members WHERE player_id = ?',
      )
        .bind(auth.playerId)
        .first<{ cnt: number }>(),
    ]);
    if (Number(memberCountRow?.cnt ?? 0) >= MAX_GROUP_MEMBERS) {
      return errorResponse('GROUP_FULL', 'Bu ders halkası dolu (30/30).', 409);
    }
    if (Number(myGroupCountRow?.cnt ?? 0) >= MAX_GROUPS_PER_PLAYER) {
      return errorResponse(
        'GROUP_LIMIT_REACHED',
        `En fazla ${MAX_GROUPS_PER_PLAYER} halkaya üye olabilirsin.`,
        400,
      );
    }
  }

  const nickname = await resolvePlayerNickname(env.DB, body.nickname, auth.playerId);
  await env.DB.prepare(
    `INSERT INTO study_group_members (group_code, player_id, nickname, joined_at)
     VALUES (?, ?, ?, ?)
     ON CONFLICT(group_code, player_id) DO UPDATE SET
       nickname = excluded.nickname`,
  )
    .bind(groupCode, auth.playerId, nickname, Date.now())
    .run();

  logInfo('study_group_joined', { groupCode, playerId: auth.playerId });
  return jsonResponse({ status: 'joined', groupCode, name: groupRow.name });
}

export async function handleLeaveGroup(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const tokenHash = await sha256Hex(auth.token);
  const authorized = await verifyExistingOrBindSession(env.DB, auth.playerId, tokenHash);
  if (!authorized) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  let body: { groupCode?: unknown };
  try {
    const parsed = await request.json();
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed as { groupCode?: unknown };
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const groupCode =
    typeof body.groupCode === 'string' ? body.groupCode.trim().toUpperCase() : '';
  if (!GROUP_CODE_RE.test(groupCode)) {
    return errorResponse('INVALID_GROUP_CODE', 'Geçersiz halka kodu.', 400);
  }

  await env.DB.prepare(
    'DELETE FROM study_group_members WHERE group_code = ? AND player_id = ?',
  )
    .bind(groupCode, auth.playerId)
    .run();

  const remaining = await env.DB.prepare(
    'SELECT COUNT(*) AS cnt FROM study_group_members WHERE group_code = ?',
  )
    .bind(groupCode)
    .first<{ cnt: number }>();
  if (Number(remaining?.cnt ?? 0) === 0) {
    await env.DB.prepare('DELETE FROM study_groups WHERE group_code = ?')
      .bind(groupCode)
      .run();
  }

  logInfo('study_group_left', { groupCode, playerId: auth.playerId });
  return jsonResponse({ status: 'left', groupCode });
}

export async function handleGetMyGroups(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const tokenHash = await sha256Hex(auth.token);
  const authorized = await verifyExistingOrBindSession(env.DB, auth.playerId, tokenHash);
  if (!authorized) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  const url = new URL(request.url);
  const dateKey = url.searchParams.get('date')?.trim() ?? '';
  if (!isValidDateKey(dateKey)) {
    return errorResponse('INVALID_DATE', 'Query parameter date=YYYY-MM-DD is required', 400);
  }

  const { weekKey, startKey, endKey } = isoWeekRange(dateKey);
  const groupRowsRes = await env.DB.prepare(
    `SELECT g.group_code, g.name, g.owner_player_id
     FROM study_groups g
     INNER JOIN study_group_members m ON m.group_code = g.group_code
     WHERE m.player_id = ?
     ORDER BY m.joined_at ASC`,
  )
    .bind(auth.playerId)
    .all<{ group_code: string; name: string; owner_player_id: string }>();

  const myGroups = groupRowsRes.results ?? [];
  const groups = await Promise.all(
    myGroups.map(async (g) => {
      const membersRes = await env.DB.prepare(
        `SELECT
           m.player_id,
           COALESCE(
             (SELECT ps.nickname FROM player_sync ps WHERE ps.player_id = m.player_id),
             m.nickname
           ) AS nickname,
           COALESCE(
             (SELECT SUM(d.score) FROM daily_leaderboard d
              WHERE d.player_id = m.player_id AND d.date_key >= ? AND d.date_key <= ?),
             0
           ) AS weekly_score
         FROM study_group_members m
         WHERE m.group_code = ?
         ORDER BY weekly_score DESC, m.joined_at ASC
         LIMIT ?`,
      )
        .bind(startKey, endKey, g.group_code, MAX_GROUP_MEMBERS)
        .all<{ player_id: string; nickname: string; weekly_score: number }>();

      const rawMembers = membersRes.results ?? [];
      const entries = await Promise.all(
        rawMembers.map(async (row, idx) => {
          const isCurrentPlayer = row.player_id === auth.playerId;
          const publicId = isCurrentPlayer
            ? row.player_id
            : await toPublicPlayerId(row.player_id);
          return {
            playerId: publicId,
            nickname: row.nickname,
            weeklyScore: Number(row.weekly_score),
            rank: idx + 1,
            isCurrentPlayer,
          };
        }),
      );

      return {
        groupCode: g.group_code,
        name: g.name,
        memberCount: entries.length,
        maxMembers: MAX_GROUP_MEMBERS,
        isOwner: g.owner_player_id === auth.playerId,
        entries,
      };
    }),
  );

  return jsonResponse({ weekKey, groups });
}
