import {
  errorResponse,
  isValidDateKey,
  isValidPlayerId,
  jsonResponse,
  toPublicPlayerId,
} from '../utils';

const TIER_NAMES = ['Çırak Ligi', 'Kâtip Ligi', 'Müderris Ligi', 'Divan Ligi', 'Allâme Ligi'] as const;
const MAX_COHORT_SIZE = 20;

interface CohortMemberRow {
  player_id: string;
  nickname: string;
  weekly_score: number;
}

export function isoWeekRange(dateKey: string): { weekKey: string; startKey: string; endKey: string } {
  const [y, m, d] = dateKey.split('-').map(Number);
  const dt = new Date(Date.UTC(y, m - 1, d));
  const isoDay = dt.getUTCDay() === 0 ? 7 : dt.getUTCDay();
  const monday = new Date(dt.getTime() - (isoDay - 1) * 86400000);
  const sunday = new Date(monday.getTime() + 6 * 86400000);
  const thursday = new Date(monday.getTime() + 3 * 86400000);
  const yearStart = new Date(Date.UTC(thursday.getUTCFullYear(), 0, 1));
  const weekNo = Math.floor((thursday.getTime() - yearStart.getTime()) / (7 * 86400000)) + 1;

  const fmt = (t: Date): string =>
    `${t.getUTCFullYear().toString().padStart(4, '0')}-${(t.getUTCMonth() + 1)
      .toString()
      .padStart(2, '0')}-${t.getUTCDate().toString().padStart(2, '0')}`;

  return {
    weekKey: `${thursday.getUTCFullYear()}-W${weekNo.toString().padStart(2, '0')}`,
    startKey: fmt(monday),
    endKey: fmt(sunday),
  };
}

interface TierStateRow {
  current_tier: number;
  last_settled_week: string | null;
  last_outcome: string | null;
  last_rank: number | null;
}

interface PrevMemberRow {
  week_key: string;
  tier: number;
  cohort_id: number;
}

export function computeTierFromTotal(totalScore: number): number {
  if (totalScore >= 1100) return 4;
  if (totalScore >= 650) return 3;
  if (totalScore >= 320) return 2;
  if (totalScore >= 120) return 1;
  return 0;
}

function computeZoneCounts(tier: number, cohortLen: number): {
  promotionCount: number;
  demotionCount: number;
} {
  const promotionCount =
    tier >= 4 || cohortLen <= 1
      ? 0
      : cohortLen >= 6
        ? 5
        : Math.max(1, Math.min(3, cohortLen - 1));
  const demotionCount = tier > 0 && cohortLen >= 10 ? 3 : 0;
  return { promotionCount, demotionCount };
}

export async function settlePlayerTierForWeek(
  db: D1Database,
  playerId: string,
  currentWeekKey: string,
): Promise<number> {
  const existingState = await db
    .prepare(
      'SELECT current_tier, last_settled_week, last_outcome, last_rank FROM weekly_league_tiers WHERE player_id = ?',
    )
    .bind(playerId)
    .first<TierStateRow>();

  const prevMember = await db
    .prepare(
      `SELECT week_key, tier, cohort_id
       FROM weekly_league_members
       WHERE player_id = ? AND week_key < ?
       ORDER BY week_key DESC
       LIMIT 1`,
    )
    .bind(playerId, currentWeekKey)
    .first<PrevMemberRow>();

  const nowMs = Date.now();
  if (prevMember && existingState?.last_settled_week !== prevMember.week_key) {
    const prevTier = Number(prevMember.tier);
    const prevRowsRes = await db
      .prepare(
        `SELECT player_id, nickname, weekly_score
         FROM weekly_league_members
         WHERE week_key = ? AND tier = ? AND cohort_id = ?
         ORDER BY weekly_score DESC, updated_at ASC
         LIMIT ?`,
      )
      .bind(prevMember.week_key, prevTier, Number(prevMember.cohort_id), MAX_COHORT_SIZE)
      .all<CohortMemberRow>();

    const prevRows = prevRowsRes.results ?? [];
    const idx = prevRows.findIndex((r) => r.player_id === playerId);
    const rank = idx >= 0 ? idx + 1 : prevRows.length + 1;
    const { promotionCount, demotionCount } = computeZoneCounts(prevTier, prevRows.length);

    let nextTier = prevTier;
    let outcome: 'promoted' | 'stayed' | 'demoted' = 'stayed';
    if (promotionCount > 0 && rank <= promotionCount && nextTier < 4) {
      nextTier += 1;
      outcome = 'promoted';
    } else if (
      demotionCount > 0 &&
      rank > prevRows.length - demotionCount &&
      nextTier > 0
    ) {
      nextTier -= 1;
      outcome = 'demoted';
    }

    await db
      .prepare(
        `INSERT INTO weekly_league_tiers (player_id, current_tier, last_settled_week, last_outcome, last_rank, updated_at)
         VALUES (?, ?, ?, ?, ?, ?)
         ON CONFLICT(player_id) DO UPDATE SET
           current_tier = excluded.current_tier,
           last_settled_week = excluded.last_settled_week,
           last_outcome = excluded.last_outcome,
           last_rank = excluded.last_rank,
           updated_at = excluded.updated_at`,
      )
      .bind(playerId, nextTier, prevMember.week_key, outcome, rank, nowMs)
      .run();
    return nextTier;
  }

  if (existingState) {
    return Number(existingState.current_tier);
  }

  const allTimeRow = await db
    .prepare('SELECT COALESCE(SUM(score), 0) AS s FROM daily_leaderboard WHERE player_id = ?')
    .bind(playerId)
    .first<{ s: number }>();
  const initialTier = computeTierFromTotal(Number(allTimeRow?.s ?? 0));

  await db
    .prepare(
      `INSERT INTO weekly_league_tiers (player_id, current_tier, last_settled_week, last_outcome, last_rank, updated_at)
       VALUES (?, ?, NULL, NULL, NULL, ?)
       ON CONFLICT(player_id) DO NOTHING`,
    )
    .bind(playerId, initialTier, nowMs)
    .run();

  return initialTier;
}

export async function syncPlayerWeeklyCohort(
  env: Env,
  params: { dateKey: string; playerId: string; nickname: string },
): Promise<{ weekKey: string; tier: number; cohortId: number }> {
  const { weekKey, startKey, endKey } = isoWeekRange(params.dateKey);
  const nowMs = Date.now();

  const weeklyRow = await env.DB.prepare(
    'SELECT COALESCE(SUM(score), 0) AS s FROM daily_leaderboard WHERE player_id = ? AND date_key >= ? AND date_key <= ?',
  )
    .bind(params.playerId, startKey, endKey)
    .first<{ s: number }>();
  const weeklyScore = Number(weeklyRow?.s ?? 0);

  const existing = await env.DB.prepare(
    'SELECT tier, cohort_id FROM weekly_league_members WHERE week_key = ? AND player_id = ?',
  )
    .bind(weekKey, params.playerId)
    .first<{ tier: number; cohort_id: number }>();

  if (existing) {
    await env.DB.prepare(
      'UPDATE weekly_league_members SET nickname = ?, weekly_score = ?, updated_at = ? WHERE week_key = ? AND player_id = ?',
    )
      .bind(params.nickname, weeklyScore, nowMs, weekKey, params.playerId)
      .run();
    return { weekKey, tier: Number(existing.tier), cohortId: Number(existing.cohort_id) };
  }

  const tier = await settlePlayerTierForWeek(env.DB, params.playerId, weekKey);

  const openCohort = await env.DB.prepare(
    `SELECT cohort_id, COUNT(*) AS cnt
     FROM weekly_league_members
     WHERE week_key = ? AND tier = ?
     GROUP BY cohort_id
     HAVING cnt < ?
     ORDER BY cohort_id DESC
     LIMIT 1`,
  )
    .bind(weekKey, tier, MAX_COHORT_SIZE)
    .first<{ cohort_id: number; cnt: number }>();

  let cohortId = openCohort?.cohort_id ? Number(openCohort.cohort_id) : 0;
  if (cohortId <= 0) {
    const maxRow = await env.DB.prepare(
      'SELECT COALESCE(MAX(cohort_id), 0) + 1 AS next_id FROM weekly_league_members WHERE week_key = ? AND tier = ?',
    )
      .bind(weekKey, tier)
      .first<{ next_id: number }>();
    cohortId = Math.max(1, Number(maxRow?.next_id ?? 1));
  }

  await env.DB.prepare(
    `INSERT INTO weekly_league_members (week_key, tier, cohort_id, player_id, nickname, weekly_score, updated_at)
     VALUES (?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(week_key, player_id) DO UPDATE SET
       nickname = excluded.nickname,
       weekly_score = excluded.weekly_score,
       updated_at = excluded.updated_at`,
  )
    .bind(weekKey, tier, cohortId, params.playerId, params.nickname, weeklyScore, nowMs)
    .run();

  return { weekKey, tier, cohortId };
}

export async function handleGetWeeklyLeague(request: Request, env: Env): Promise<Response> {
  const url = new URL(request.url);
  const dateKey = url.searchParams.get('date')?.trim() ?? '';
  if (!isValidDateKey(dateKey)) {
    return errorResponse('INVALID_DATE', 'Query parameter date=YYYY-MM-DD is required', 400);
  }
  const rawPlayerId = url.searchParams.get('playerId')?.trim() ?? null;
  const playerId = rawPlayerId && isValidPlayerId(rawPlayerId) ? rawPlayerId : null;

  const { weekKey, startKey, endKey } = isoWeekRange(dateKey);
  let tier = 0;
  let cohortId = 1;

  if (playerId) {
    const member = await env.DB.prepare(
      'SELECT tier, cohort_id FROM weekly_league_members WHERE week_key = ? AND player_id = ?',
    )
      .bind(weekKey, playerId)
      .first<{ tier: number; cohort_id: number }>();

    if (member) {
      tier = Number(member.tier);
      cohortId = Number(member.cohort_id);
    } else {
      const hasWeekRow = await env.DB.prepare(
        `SELECT nickname FROM daily_leaderboard
         WHERE player_id = ? AND date_key >= ? AND date_key <= ?
         ORDER BY updated_at DESC LIMIT 1`,
      )
        .bind(playerId, startKey, endKey)
        .first<{ nickname: string }>();
      if (hasWeekRow) {
        const synced = await syncPlayerWeeklyCohort(env, {
          dateKey,
          playerId,
          nickname: hasWeekRow.nickname,
        });
        tier = synced.tier;
        cohortId = synced.cohortId;
      } else {
        tier = await settlePlayerTierForWeek(env.DB, playerId, weekKey);
      }
    }
  }

  const rowsRes = await env.DB.prepare(
    `SELECT player_id, nickname, weekly_score
     FROM weekly_league_members
     WHERE week_key = ? AND tier = ? AND cohort_id = ?
     ORDER BY weekly_score DESC, updated_at ASC
     LIMIT ?`,
  )
    .bind(weekKey, tier, cohortId, MAX_COHORT_SIZE)
    .all<CohortMemberRow>();

  const rows = rowsRes.results ?? [];
  const { promotionCount, demotionCount } = computeZoneCounts(tier, rows.length);

  let lastWeekResult: {
    weekKey: string;
    outcome: string;
    rank: number;
    tier: number;
  } | null = null;
  if (playerId) {
    const tierState = await env.DB.prepare(
      'SELECT current_tier, last_settled_week, last_outcome, last_rank FROM weekly_league_tiers WHERE player_id = ?',
    )
      .bind(playerId)
      .first<TierStateRow>();
    if (tierState?.last_settled_week && tierState.last_outcome) {
      lastWeekResult = {
        weekKey: tierState.last_settled_week,
        outcome: tierState.last_outcome,
        rank: Number(tierState.last_rank ?? 1),
        tier: Number(tierState.current_tier),
      };
    }
  }

  let playerRank: number | null = null;
  const entries = await Promise.all(
    rows.map(async (row, idx) => {
      const rank = idx + 1;
      const isCurrentPlayer = playerId !== null && row.player_id === playerId;
      if (isCurrentPlayer) playerRank = rank;
      let zone: 'promotion' | 'safe' | 'demotion' = 'safe';
      if (promotionCount > 0 && rank <= promotionCount) {
        zone = 'promotion';
      } else if (demotionCount > 0 && rank > rows.length - demotionCount) {
        zone = 'demotion';
      }
      const publicId = isCurrentPlayer
        ? row.player_id
        : await toPublicPlayerId(row.player_id);
      return {
        playerId: publicId,
        nickname: row.nickname,
        weeklyScore: Number(row.weekly_score),
        rank,
        isCurrentPlayer,
        zone,
      };
    }),
  );

  return jsonResponse(
    {
      weekKey,
      tier,
      tierName: TIER_NAMES[Math.max(0, Math.min(4, tier))],
      cohortId,
      cohortSize: entries.length,
      maxCohortSize: MAX_COHORT_SIZE,
      promotionCount,
      demotionCount,
      playerRank,
      lastWeekResult,
      entries,
    },
    200,
    { 'Cache-Control': `public, max-age=${playerId ? 15 : 30}` },
  );
}
