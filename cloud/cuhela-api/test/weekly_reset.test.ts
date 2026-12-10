import test from 'node:test';
import assert from 'node:assert/strict';

import worker from '../src/index';
import { clearAllCache } from '../src/cache';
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

test('weekly leaderboard resets cleanly on ISO Monday boundary and excludes prior week scores', async () => {
  clearAllCache();
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const now = Date.now();

  // Seed Sunday 2026-12-06 (2026-W49) and Mon/Wed 2026-12-07, 2026-12-09 (2026-W50)
  await db.batch([
    db
      .prepare(
        'INSERT INTO daily_leaderboard (date_key, player_id, nickname, score, elapsed_ms, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
      )
      .bind('2026-12-06', 'ch_sunday_only_01', 'Pazarli', 9500, 12000, now - 30000),
    db
      .prepare(
        'INSERT INTO daily_leaderboard (date_key, player_id, nickname, score, elapsed_ms, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
      )
      .bind('2026-12-06', 'ch_both_weeks_02', 'Zeynep', 6000, 15000, now - 29000),
    db
      .prepare(
        'INSERT INTO daily_leaderboard (date_key, player_id, nickname, score, elapsed_ms, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
      )
      .bind('2026-12-08', 'ch_both_weeks_02', 'Zeynep', 400, 14000, now - 10000),
    db
      .prepare(
        'INSERT INTO daily_leaderboard (date_key, player_id, nickname, score, elapsed_ms, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
      )
      .bind('2026-12-09', 'ch_this_week_03', 'Helin', 850, 11000, now - 5000),
  ]);

  // Wednesday 2026-12-09 (W50: 2026-12-07..2026-12-13)
  const weeklyResp = await worker.fetch(
    new Request('https://cuhela-api.example/v1/daily/leaderboard?date=2026-12-09&scope=weekly'),
    env,
    ctx,
  );
  assert.equal(weeklyResp.status, 200);
  const weeklyJson = (await weeklyResp.json()) as {
    weekKey: string;
    weekStartDate: string;
    weekEndDate: string;
    totalPlayers: number;
    topEntries: Array<{ nickname: string; score: number; totalScore: number }>;
  };

  assert.equal(weeklyJson.weekKey, '2026-W50');
  assert.equal(weeklyJson.weekStartDate, '2026-12-07');
  assert.equal(weeklyJson.weekEndDate, '2026-12-13');
  assert.equal(weeklyJson.totalPlayers, 2);
  assert.equal(weeklyJson.topEntries[0].nickname, 'Helin');
  assert.equal(weeklyJson.topEntries[0].score, 850);
  assert.equal(weeklyJson.topEntries[1].nickname, 'Zeynep');
  assert.equal(weeklyJson.topEntries[1].score, 400);
  assert.equal(weeklyJson.topEntries[1].totalScore, 6400);
  assert.ok(!weeklyJson.topEntries.some((e) => e.nickname === 'Pazarli'));

  // All-time still keeps everyone including Pazarli
  const allResp = await worker.fetch(
    new Request('https://cuhela-api.example/v1/daily/leaderboard?date=2026-12-09&scope=all'),
    env,
    ctx,
  );
  assert.equal(allResp.status, 200);
  const allJson = (await allResp.json()) as {
    totalPlayers: number;
    topEntries: Array<{ nickname: string; score: number }>;
  };
  assert.equal(allJson.totalPlayers, 3);
  assert.equal(allJson.topEntries[0].nickname, 'Pazarli');
  assert.equal(allJson.topEntries[0].score, 9500);

  // Fresh Monday 2026-12-14 (2026-W51) with no scores yet -> true reset (0 players)
  const resetResp = await worker.fetch(
    new Request('https://cuhela-api.example/v1/daily/leaderboard?date=2026-12-14&scope=weekly'),
    env,
    ctx,
  );
  assert.equal(resetResp.status, 200);
  const resetJson = (await resetResp.json()) as {
    weekKey: string;
    weekStartDate: string;
    weekEndDate: string;
    totalPlayers: number;
    topEntries: unknown[];
  };
  assert.equal(resetJson.weekKey, '2026-W51');
  assert.equal(resetJson.weekStartDate, '2026-12-14');
  assert.equal(resetJson.weekEndDate, '2026-12-20');
  assert.equal(resetJson.totalPlayers, 0);
  assert.equal(resetJson.topEntries.length, 0);
});
