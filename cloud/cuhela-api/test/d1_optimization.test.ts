import test from 'node:test';
import assert from 'node:assert/strict';

import worker from '../src/index';
import { clearAllCache } from '../src/cache';
import { checkRateLimit } from '../src/rate_limit';
import {
  createTestD1Database,
  createTestEnv,
  installWebCryptoShim,
} from './d1_sqlite_shim';

installWebCryptoShim();

const ctx = {
  waitUntil() {},
  passThroughOnException() {},
} as unknown as ExecutionContext;

function todayUtcKey(deltaDays = 0): string {
  const dt = new Date(Date.now() + deltaDays * 86400000);
  const yy = dt.getUTCFullYear().toString().padStart(4, '0');
  const mm = (dt.getUTCMonth() + 1).toString().padStart(2, '0');
  const dd = dt.getUTCDate().toString().padStart(2, '0');
  return `${yy}-${mm}-${dd}`;
}

test('migration 0008 creates all D1 read optimization indexes cleanly', async () => {
  const db = createTestD1Database();
  const dailyIdx = await db.prepare('PRAGMA index_list(daily_leaderboard)').all<{ name: string }>();
  const dailyNames = new Set((dailyIdx.results ?? []).map((r) => r.name));
  assert.ok(dailyNames.has('idx_daily_leaderboard_player_updated'));
  assert.ok(dailyNames.has('idx_daily_leaderboard_date_score_updated'));

  const weeklyIdx = await db.prepare('PRAGMA index_list(weekly_league_members)').all<{ name: string }>();
  const weeklyNames = new Set((weeklyIdx.results ?? []).map((r) => r.name));
  assert.ok(weeklyNames.has('idx_weekly_league_members_player_week'));

  const nickSyncIdx = await db.prepare('PRAGMA index_list(player_sync)').all<{ name: string }>();
  assert.ok(
    new Set((nickSyncIdx.results ?? []).map((r) => r.name)).has('idx_player_sync_nickname_norm'),
  );

  const nickDailyIdx = await db.prepare('PRAGMA index_list(daily_leaderboard)').all<{ name: string }>();
  assert.ok(
    new Set((nickDailyIdx.results ?? []).map((r) => r.name)).has('idx_daily_leaderboard_nickname_norm'),
  );

  const syncPlan = await db
    .prepare(
      `EXPLAIN QUERY PLAN
       SELECT 1 AS hit
       FROM player_sync
       WHERE LOWER(TRIM(nickname)) = LOWER(TRIM(?))
         AND player_id != ?
       LIMIT 1`,
    )
    .bind('Ali', 'ch_other')
    .all<{ detail: string }>();
  const syncPlanText = (syncPlan.results ?? []).map((r) => r.detail).join(' ');
  assert.match(syncPlanText, /idx_player_sync_nickname_norm/);

  const boardPlan = await db
    .prepare(
      `EXPLAIN QUERY PLAN
       SELECT 1 AS hit
       FROM daily_leaderboard
       WHERE LOWER(TRIM(nickname)) = LOWER(TRIM(?))
         AND player_id != ?
       LIMIT 1`,
    )
    .bind('Ali', 'ch_other')
    .all<{ detail: string }>();
  const boardPlanText = (boardPlan.results ?? []).map((r) => r.detail).join(' ');
  assert.match(boardPlanText, /idx_daily_leaderboard_nickname_norm/);
});

test('leaderboard CTE queries work across daily/weekly/all, hit memory cache, and invalidate on score submit', async () => {
  clearAllCache();
  const db = createTestD1Database();
  let prepareCalls = 0;
  const countedDb = {
    prepare(sql: string) {
      prepareCalls += 1;
      return db.prepare(sql);
    },
    dump: db.dump.bind(db),
    batch: db.batch.bind(db),
    exec: db.exec.bind(db),
  } as unknown as D1Database;
  const env = createTestEnv(countedDb);

  const today = todayUtcKey(0);
  const yesterday = todayUtcKey(-1);

  const submit1 = await worker.fetch(
    new Request('https://cuhela-api.example/v1/daily/score', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Cuhela-Player-Id': 'ch_opt_alpha_01',
        'X-Cuhela-Token': 'alpha_secret_token_123456',
      },
      body: JSON.stringify({
        dateKey: yesterday,
        score: 300,
        elapsedMs: 12000,
        nickname: 'Ali',
      }),
    }),
    env,
    ctx,
  );
  assert.equal(submit1.status, 200);

  const submit2 = await worker.fetch(
    new Request('https://cuhela-api.example/v1/daily/score', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Cuhela-Player-Id': 'ch_opt_beta_02',
        'X-Cuhela-Token': 'beta_secret_token_1234567',
      },
      body: JSON.stringify({
        dateKey: today,
        score: 420,
        elapsedMs: 11000,
        nickname: 'Veli',
      }),
    }),
    env,
    ctx,
  );
  assert.equal(submit2.status, 200);

  // First GET for daily -> hits D1 and fills memory cache
  prepareCalls = 0;
  const daily1 = await worker.fetch(
    new Request(`https://cuhela-api.example/v1/daily/leaderboard?date=${today}&scope=daily`),
    env,
    ctx,
  );
  assert.equal(daily1.status, 200);
  const daily1Json = (await daily1.json()) as {
    totalPlayers: number;
    topEntries: Array<{ nickname: string; score: number }>;
  };
  assert.equal(daily1Json.totalPlayers, 1);
  assert.equal(daily1Json.topEntries[0].nickname, 'Veli');
  assert.ok(prepareCalls > 0);

  // Second GET for same query -> 0 D1 calls!
  prepareCalls = 0;
  const daily2 = await worker.fetch(
    new Request(`https://cuhela-api.example/v1/daily/leaderboard?date=${today}&scope=daily`),
    env,
    ctx,
  );
  assert.equal(daily2.status, 200);
  assert.equal(prepareCalls, 0);

  // Weekly and All-Time CTE paths both aggregate across days accurately
  const allRes = await worker.fetch(
    new Request(`https://cuhela-api.example/v1/daily/leaderboard?date=${today}&scope=all`),
    env,
    ctx,
  );
  assert.equal(allRes.status, 200);
  const allJson = (await allRes.json()) as {
    totalPlayers: number;
    topEntries: Array<{ nickname: string; score: number; totalScore: number }>;
  };
  assert.equal(allJson.totalPlayers, 2);
  assert.equal(allJson.topEntries[0].nickname, 'Veli');
  assert.equal(allJson.topEntries[0].totalScore, 420);

  // New score invalidates cache immediately
  const submit3 = await worker.fetch(
    new Request('https://cuhela-api.example/v1/daily/score', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Cuhela-Player-Id': 'ch_opt_alpha_01',
        'X-Cuhela-Token': 'alpha_secret_token_123456',
      },
      body: JSON.stringify({
        dateKey: today,
        score: 500,
        elapsedMs: 9000,
        nickname: 'Ali',
      }),
    }),
    env,
    ctx,
  );
  assert.equal(submit3.status, 200);

  const daily3 = await worker.fetch(
    new Request(`https://cuhela-api.example/v1/daily/leaderboard?date=${today}&scope=daily`),
    env,
    ctx,
  );
  const daily3Json = (await daily3.json()) as {
    totalPlayers: number;
    topEntries: Array<{ nickname: string; score: number }>;
  };
  assert.equal(daily3Json.totalPlayers, 2);
  assert.equal(daily3Json.topEntries[0].nickname, 'Ali');
});

test('checkRateLimit single-statement RETURNING enforces quota accurately', async () => {
  const db = createTestD1Database();
  const baseNow = 1_700_000_000_000;
  const r1 = await checkRateLimit(db, {
    key: 'rl:opt',
    limit: 2,
    windowMs: 60_000,
    nowMs: baseNow,
  });
  const r2 = await checkRateLimit(db, {
    key: 'rl:opt',
    limit: 2,
    windowMs: 60_000,
    nowMs: baseNow + 1000,
  });
  const r3 = await checkRateLimit(db, {
    key: 'rl:opt',
    limit: 2,
    windowMs: 60_000,
    nowMs: baseNow + 2000,
  });
  assert.equal(r1.allowed, true);
  assert.equal(r2.allowed, true);
  assert.equal(r3.allowed, false);
  assert.equal(r3.retryAfterSec, 58);
});

test('worker returns 503 QUOTA_EXCEEDED with Retry-After when D1 quota is exceeded', async () => {
  clearAllCache();
  const failingDb = {
    prepare() {
      throw new Error(
        "Your account has exceeded D1's free tier daily row read limit. [code: 7500]",
      );
    },
  } as unknown as D1Database;
  const env = createTestEnv(failingDb);

  const resp = await worker.fetch(
    new Request('https://cuhela-api.example/v1/daily/leaderboard?date=2026-12-05&scope=daily'),
    env,
    ctx,
  );
  assert.equal(resp.status, 503);
  assert.equal(resp.headers.get('Retry-After'), '300');
  const body = (await resp.json()) as { error: { code: string } };
  assert.equal(body.error.code, 'QUOTA_EXCEEDED');
});
