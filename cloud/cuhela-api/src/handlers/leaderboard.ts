import {
  errorResponse,
  extractAuthHeaders,
  isValidDateKey,
  isValidPlayerId,
  jsonResponse,
  logInfo,
  sanitizeNickname,
} from '../utils';

interface LeaderboardRow {
  player_id: string;
  nickname: string;
  score: number;
  elapsed_ms: number;
}

interface SubmitScoreBody {
  dateKey?: unknown;
  score?: unknown;
  elapsedMs?: unknown;
  nickname?: unknown;
}

export async function fetchLeaderboardSummary(
  env: Env,
  dateKey: string,
  playerId: string | null,
): Promise<Record<string, unknown>> {
  const topRes = await env.DB.prepare(
    `SELECT player_id, nickname, score, elapsed_ms
     FROM daily_leaderboard
     WHERE date_key = ?
     ORDER BY score DESC, elapsed_ms ASC
     LIMIT 10`,
  )
    .bind(dateKey)
    .all<LeaderboardRow>();

  const totalRow = await env.DB.prepare(
    'SELECT COUNT(*) AS total FROM daily_leaderboard WHERE date_key = ?',
  )
    .bind(dateKey)
    .first<{ total: number }>();

  const totalPlayers = Number(totalRow?.total ?? 0);
  let playerRank: number | null = null;
  let percentile: number | null = null;
  let playerScore: number | null = null;

  if (playerId && isValidPlayerId(playerId)) {
    const me = await env.DB.prepare(
      'SELECT score, elapsed_ms FROM daily_leaderboard WHERE date_key = ? AND player_id = ?',
    )
      .bind(dateKey, playerId)
      .first<{ score: number; elapsed_ms: number }>();

    if (me && totalPlayers > 0) {
      playerScore = me.score;
      const aheadRow = await env.DB.prepare(
        `SELECT COUNT(*) AS ahead
         FROM daily_leaderboard
         WHERE date_key = ?
           AND (score > ? OR (score = ? AND elapsed_ms < ?))`,
      )
        .bind(dateKey, me.score, me.score, me.elapsed_ms)
        .first<{ ahead: number }>();

      const rank = Number(aheadRow?.ahead ?? 0) + 1;
      playerRank = rank;
      percentile = Math.max(1, Math.min(100, Math.round((rank / totalPlayers) * 100)));
    }
  }

  const topEntries = (topRes.results ?? []).map((row, index) => ({
    playerId: row.player_id,
    nickname: row.nickname,
    score: row.score,
    elapsedMs: row.elapsed_ms,
    rank: index + 1,
    isCurrentPlayer: playerId !== null && row.player_id === playerId,
  }));

  return {
    dateKey,
    totalPlayers,
    playerRank,
    percentile,
    playerScore,
    topEntries,
  };
}

export async function handleSubmitDailyScore(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  let body: SubmitScoreBody;
  try {
    body = (await request.json()) as SubmitScoreBody;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const dateKey = typeof body.dateKey === 'string' ? body.dateKey.trim() : '';
  const score = typeof body.score === 'number' ? body.score : -1;
  const elapsedMs = typeof body.elapsedMs === 'number' ? body.elapsedMs : -1;

  if (
    !isValidDateKey(dateKey) ||
    !Number.isInteger(score) ||
    score < 0 ||
    score > 27 ||
    !Number.isInteger(elapsedMs) ||
    elapsedMs < 0 ||
    elapsedMs > 3600000
  ) {
    return errorResponse('INVALID_SCORE', 'Invalid dateKey, score (0..27) or elapsedMs', 400);
  }

  const nickname = sanitizeNickname(body.nickname);
  const nowMs = Date.now();

  await env.DB.prepare(
    `INSERT INTO daily_leaderboard (date_key, player_id, nickname, score, elapsed_ms, updated_at)
     VALUES (?, ?, ?, ?, ?, ?)
     ON CONFLICT(date_key, player_id) DO UPDATE SET
       nickname = excluded.nickname,
       score = CASE
         WHEN excluded.score > daily_leaderboard.score THEN excluded.score
         ELSE daily_leaderboard.score
       END,
       elapsed_ms = CASE
         WHEN excluded.score > daily_leaderboard.score THEN excluded.elapsed_ms
         WHEN excluded.score = daily_leaderboard.score
              AND excluded.elapsed_ms < daily_leaderboard.elapsed_ms
           THEN excluded.elapsed_ms
         ELSE daily_leaderboard.elapsed_ms
       END,
       updated_at = excluded.updated_at`,
  )
    .bind(dateKey, auth.playerId, nickname, score, elapsedMs, nowMs)
    .run();

  logInfo('daily_score_submitted', { dateKey, playerId: auth.playerId, score });
  const summary = await fetchLeaderboardSummary(env, dateKey, auth.playerId);
  return jsonResponse(summary);
}

export async function handleGetDailyLeaderboard(
  request: Request,
  env: Env,
): Promise<Response> {
  const url = new URL(request.url);
  const dateKey = url.searchParams.get('date')?.trim() ?? '';
  if (!isValidDateKey(dateKey)) {
    return errorResponse('INVALID_DATE', 'Query parameter date=YYYY-MM-DD is required', 400);
  }
  const playerIdParam = url.searchParams.get('playerId')?.trim() ?? null;
  const playerId = playerIdParam && isValidPlayerId(playerIdParam) ? playerIdParam : null;
  const summary = await fetchLeaderboardSummary(env, dateKey, playerId);
  const maxAge = playerId ? 15 : 30;
  return jsonResponse(summary, 200, { 'Cache-Control': `public, max-age=${maxAge}` });
}
