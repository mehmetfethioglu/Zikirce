import { verifyExistingOrBindSession } from '../auth/session';
import {
  getCachedJson,
  invalidateCacheByPrefix,
  setCachedJson,
  tryEdgeCacheDelete,
  tryEdgeCacheMatch,
  tryEdgeCachePut,
} from '../cache';
import { checkRateLimit, rateLimitResponse } from '../rate_limit';
import { isoWeekRange } from '../week';
import { resolveUniqueNickname } from './nickname';
import { syncPlayerWeeklyCohort } from './league';
import {
  fetchWeeklyTop4,
  notifyWeeklyTop3Overtakes,
  type WeeklyTopEntry,
} from './push';
import {
  errorResponse,
  extractAuthHeaders,
  isDateKeyWithinWindow,
  isValidDateKey,
  isValidPlayerId,
  jsonResponse,
  logInfo,
  sha256Hex,
  toPublicPlayerId,
} from '../utils';

export const MAX_DAILY_SCORE = 25000;

export type LeaderboardScope = 'daily' | 'weekly' | 'all';

interface LeaderboardRow {
  player_id: string;
  nickname: string;
  score: number;
  elapsed_ms: number;
  total_score: number;
}

interface SubmitScoreBody {
  dateKey?: unknown;
  score?: unknown;
  elapsedMs?: unknown;
  nickname?: unknown;
}

function parseScope(raw: string | null): LeaderboardScope {
  if (raw === 'weekly' || raw === 'all') return raw;
  return 'daily';
}

export async function fetchLeaderboardSummary(
  env: Env,
  dateKey: string,
  playerId: string | null,
  scope: LeaderboardScope = 'daily',
): Promise<Record<string, unknown>> {
  let topResults: LeaderboardRow[] = [];
  let totalPlayers = 0;
  let playerRank: number | null = null;
  let percentile: number | null = null;
  let playerScore: number | null = null;
  let playerTotalScore: number | null = null;
  const weekMeta = scope === 'weekly' ? isoWeekRange(dateKey) : null;

  if (playerId && isValidPlayerId(playerId)) {
    const totalScoreRow = await env.DB.prepare(
      'SELECT COALESCE(SUM(score), 0) AS total_score FROM daily_leaderboard WHERE player_id = ?',
    )
      .bind(playerId)
      .first<{ total_score: number }>();
    if (totalScoreRow && Number(totalScoreRow.total_score) > 0) {
      playerTotalScore = Number(totalScoreRow.total_score);
    }
  }

  if (scope === 'daily') {
    const topRes = await env.DB.prepare(
      `WITH top10 AS (
         SELECT d.player_id, d.nickname, d.score, d.elapsed_ms, d.updated_at
         FROM daily_leaderboard d
         WHERE d.date_key = ?
         ORDER BY d.score DESC, d.updated_at ASC
         LIMIT 10
       )
       SELECT
         top10.player_id,
         top10.nickname,
         top10.score,
         top10.elapsed_ms,
         COALESCE(
           (SELECT SUM(d2.score) FROM daily_leaderboard d2 WHERE d2.player_id = top10.player_id),
           top10.score
         ) AS total_score
       FROM top10
       ORDER BY top10.score DESC, top10.updated_at ASC`,
    )
      .bind(dateKey)
      .all<LeaderboardRow>();
    topResults = topRes.results ?? [];

    const totalRow = await env.DB.prepare(
      'SELECT COUNT(*) AS total FROM daily_leaderboard WHERE date_key = ?',
    )
      .bind(dateKey)
      .first<{ total: number }>();
    totalPlayers = Number(totalRow?.total ?? 0);

    if (playerId && isValidPlayerId(playerId)) {
      const me = await env.DB.prepare(
        'SELECT score, updated_at FROM daily_leaderboard WHERE date_key = ? AND player_id = ?',
      )
        .bind(dateKey, playerId)
        .first<{ score: number; updated_at: number }>();

      if (me && totalPlayers > 0) {
        playerScore = me.score;
        const aheadRow = await env.DB.prepare(
          `SELECT COUNT(*) AS ahead
           FROM daily_leaderboard
           WHERE date_key = ?
             AND (score > ? OR (score = ? AND updated_at < ?))`,
        )
          .bind(dateKey, me.score, me.score, me.updated_at)
          .first<{ ahead: number }>();

        const rank = Number(aheadRow?.ahead ?? 0) + 1;
        playerRank = rank;
        percentile = Math.max(1, Math.min(100, Math.round((rank / totalPlayers) * 100)));
      }
    }
  } else {
    const whereClause = scope === 'weekly' ? 'WHERE d.date_key >= ? AND d.date_key <= ?' : '';
    const rangeBinds = weekMeta ? [weekMeta.startKey, weekMeta.endKey] : [];

    const totalScoreProjection =
      scope === 'all'
        ? 'top10.score AS total_score'
        : `COALESCE(
             (SELECT SUM(d3.score) FROM daily_leaderboard d3 WHERE d3.player_id = top10.player_id),
             top10.score
           ) AS total_score`;

    const topRes = await env.DB.prepare(
      `WITH top10 AS (
         SELECT
           d.player_id,
           MAX(d.nickname) AS fallback_nickname,
           SUM(d.score) AS score,
           MIN(d.updated_at) AS first_ts
         FROM daily_leaderboard d
         ${whereClause}
         GROUP BY d.player_id
         ORDER BY score DESC, first_ts ASC
         LIMIT 10
       )
       SELECT
         top10.player_id,
         COALESCE(
           (SELECT d2.nickname FROM daily_leaderboard d2
            WHERE d2.player_id = top10.player_id
            ORDER BY d2.updated_at DESC LIMIT 1),
           top10.fallback_nickname
         ) AS nickname,
         top10.score AS score,
         0 AS elapsed_ms,
         ${totalScoreProjection}
       FROM top10
       ORDER BY top10.score DESC, top10.first_ts ASC`,
    )
      .bind(...rangeBinds)
      .all<LeaderboardRow>();
    topResults = topRes.results ?? [];

    const totalRow = await env.DB.prepare(
      `SELECT COUNT(DISTINCT d.player_id) AS total FROM daily_leaderboard d ${whereClause}`,
    )
      .bind(...rangeBinds)
      .first<{ total: number }>();
    totalPlayers = Number(totalRow?.total ?? 0);

    if (playerId && isValidPlayerId(playerId)) {
      const meWhere =
        scope === 'weekly'
          ? 'WHERE d.player_id = ? AND d.date_key >= ? AND d.date_key <= ?'
          : 'WHERE d.player_id = ?';
      const meBinds = weekMeta
        ? [playerId, weekMeta.startKey, weekMeta.endKey]
        : [playerId];
      const me = await env.DB.prepare(
        `SELECT SUM(d.score) AS score, MIN(d.updated_at) AS first_ts
         FROM daily_leaderboard d ${meWhere}`,
      )
        .bind(...meBinds)
        .first<{ score: number | null; first_ts: number | null }>();

      if (me && me.score !== null && me.first_ts !== null && totalPlayers > 0) {
        playerScore = Number(me.score);
        const aheadRow = await env.DB.prepare(
          `SELECT COUNT(*) AS ahead FROM (
             SELECT d.player_id, SUM(d.score) AS s, MIN(d.updated_at) AS ts
             FROM daily_leaderboard d
             ${whereClause}
             GROUP BY d.player_id
             HAVING SUM(d.score) > ? OR (SUM(d.score) = ? AND MIN(d.updated_at) < ?)
           )`,
        )
          .bind(...rangeBinds, playerScore, playerScore, Number(me.first_ts))
          .first<{ ahead: number }>();

        const rank = Number(aheadRow?.ahead ?? 0) + 1;
        playerRank = rank;
        percentile = Math.max(1, Math.min(100, Math.round((rank / totalPlayers) * 100)));
      }
    }
  }

  const topEntries = await Promise.all(
    topResults.map(async (row, index) => {
      const isCurrentPlayer = playerId !== null && row.player_id === playerId;
      const publicId = isCurrentPlayer
        ? row.player_id
        : await toPublicPlayerId(row.player_id);
      return {
        playerId: publicId,
        nickname: row.nickname,
        score: Number(row.score),
        elapsedMs: Number(row.elapsed_ms ?? 0),
        totalScore: Number(row.total_score ?? row.score),
        rank: index + 1,
        isCurrentPlayer,
      };
    }),
  );

  return {
    dateKey,
    scope,
    ...(weekMeta
      ? {
          weekKey: weekMeta.weekKey,
          weekStartDate: weekMeta.startKey,
          weekEndDate: weekMeta.endKey,
        }
      : {}),
    totalPlayers,
    playerRank,
    percentile,
    playerScore,
    playerTotalScore,
    topEntries,
  };
}

export async function handleSubmitDailyScore(
  request: Request,
  env: Env,
  ctx?: ExecutionContext,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const rl = await checkRateLimit(env.DB, {
    key: `score:${auth.playerId}`,
    limit: 15,
    windowMs: 60_000,
  });
  if (!rl.allowed) {
    return rateLimitResponse(rl.retryAfterSec);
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

  let body: SubmitScoreBody;
  try {
    body = (await request.json()) as SubmitScoreBody;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const dateKey = typeof body.dateKey === 'string' ? body.dateKey.trim() : '';
  const score = typeof body.score === 'number' ? body.score : -1;
  const elapsedMs = typeof body.elapsedMs === 'number' ? body.elapsedMs : -1;

  if (!isValidDateKey(dateKey) || !isDateKeyWithinWindow(dateKey)) {
    return errorResponse(
      'INVALID_DATE_WINDOW',
      'Date key must be within +/- 1 UTC day of today',
      400,
    );
  }

  if (
    !Number.isInteger(score) ||
    score < 0 ||
    score > MAX_DAILY_SCORE ||
    !Number.isInteger(elapsedMs) ||
    elapsedMs < 0 ||
    elapsedMs > 3600000
  ) {
    return errorResponse(
      'INVALID_SCORE',
      `Invalid score (0..${MAX_DAILY_SCORE}) or elapsedMs`,
      400,
    );
  }

  const nickname = await resolveUniqueNickname(env.DB, body.nickname, auth.playerId);
  const nowMs = Date.now();
  const weekMeta = isoWeekRange(dateKey);
  let prevWeeklyTop: WeeklyTopEntry[] = [];
  try {
    prevWeeklyTop = await fetchWeeklyTop4(env.DB, weekMeta.startKey, weekMeta.endKey);
  } catch {
    prevWeeklyTop = [];
  }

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

  try {
    await syncPlayerWeeklyCohort(env, { dateKey, playerId: auth.playerId, nickname });
  } catch {
    // Keep score submission resilient if cohort sync hits an edge case.
  }

  if (prevWeeklyTop.length > 0) {
    const overtakeTask = (async () => {
      try {
        const nextWeeklyTop = await fetchWeeklyTop4(env.DB, weekMeta.startKey, weekMeta.endKey);
        const submitterEntry = nextWeeklyTop.find((r) => r.player_id === auth.playerId);
        if (!submitterEntry) return;
        await notifyWeeklyTop3Overtakes(env, {
          prevTop: prevWeeklyTop,
          nextTop: nextWeeklyTop,
          submitterPlayerId: auth.playerId,
          submitterNickname: nickname,
          submitterWeeklyScore: submitterEntry.score,
          nowMs,
        });
      } catch {
        // Never block score submission if push delivery encounters an error.
      }
    })();
    if (ctx) {
      ctx.waitUntil(overtakeTask);
    } else {
      await overtakeTask;
    }
  }

  invalidateCacheByPrefix('lb:');
  const base = `${new URL(request.url).origin}/v1/daily/leaderboard?date=${encodeURIComponent(dateKey)}`;
  const pid = encodeURIComponent(auth.playerId);
  const scopes = ['', '&scope=daily', '&scope=weekly', '&scope=all'];
  tryEdgeCacheDelete(scopes.flatMap((s) => [`${base}&playerId=${pid}${s}`, `${base}${s}`]), ctx);
  logInfo('daily_score_submitted', { dateKey, playerId: auth.playerId, score });
  const summary = await fetchLeaderboardSummary(env, dateKey, auth.playerId, 'daily');
  return jsonResponse(summary);
}

export async function handleGetDailyLeaderboard(
  request: Request,
  env: Env,
  ctx?: ExecutionContext,
): Promise<Response> {
  const url = new URL(request.url);
  const dateKey = url.searchParams.get('date')?.trim() ?? '';
  if (!isValidDateKey(dateKey)) {
    return errorResponse('INVALID_DATE', 'Query parameter date=YYYY-MM-DD is required', 400);
  }
  const edgeHit = await tryEdgeCacheMatch(request);
  if (edgeHit) {
    return edgeHit;
  }

  const playerIdParam = url.searchParams.get('playerId')?.trim() ?? null;
  const playerId = playerIdParam && isValidPlayerId(playerIdParam) ? playerIdParam : null;
  const scope = parseScope(url.searchParams.get('scope')?.trim() ?? null);
  const periodKey =
    scope === 'weekly'
      ? isoWeekRange(dateKey).weekKey
      : scope === 'all'
        ? 'all'
        : dateKey;
  const cacheKey = `lb:${scope}:${periodKey}:${playerId ?? 'anon'}`;
  const maxAge = scope === 'daily' ? 30 : scope === 'weekly' ? 45 : 90;

  const cached = getCachedJson(cacheKey);
  if (cached) {
    const resp = jsonResponse(cached, 200, { 'Cache-Control': `public, max-age=${maxAge}` });
    tryEdgeCachePut(request, resp, ctx);
    return resp;
  }

  const summary = await fetchLeaderboardSummary(env, dateKey, playerId, scope);
  setCachedJson(cacheKey, summary, maxAge * 1000);
  const resp = jsonResponse(summary, 200, { 'Cache-Control': `public, max-age=${maxAge}` });
  tryEdgeCachePut(request, resp, ctx);
  return resp;
}
