import test from 'node:test';
import assert from 'node:assert/strict';

import worker from '../src/index';
import { checkRateLimit } from '../src/rate_limit';
import {
  handleChallengeLanding,
  handleDuelLanding,
} from '../src/handlers/challenge_link';
import { MAX_DAILY_SCORE } from '../src/handlers/leaderboard';
import { sha256Hex } from '../src/utils';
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

function authHeaders(playerId: string, token: string): Record<string, string> {
  return {
    'Content-Type': 'application/json',
    'X-Cuhela-Player-Id': playerId,
    'X-Cuhela-Token': token,
  };
}

test('handleSubmitDailyScore rejects hijacking existing player with wrong token (403)', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const dateKey = todayUtcKey(0);

  const playerId = 'ch_owner_player_01';
  const ownerToken = 'owner_secret_token_1234567890';
  const ownerHash = await sha256Hex(ownerToken);

  await db
    .prepare(
      `INSERT INTO player_sync (player_id, token_hash, nickname, progress_json, updated_at, created_at)
       VALUES (?, ?, ?, ?, ?, ?)`,
    )
    .bind(playerId, ownerHash, 'AsilOkur', '{}', Date.now(), Date.now())
    .run();

  const attackerReq = new Request('https://api.example.com/v1/daily/score', {
    method: 'POST',
    headers: authHeaders(playerId, 'attacker_forged_token_999999999'),
    body: JSON.stringify({
      dateKey,
      score: 350,
      elapsedMs: 42000,
      nickname: 'Corsan',
    }),
  });

  const resp = await worker.fetch(attackerReq, env, ctx);
  assert.equal(resp.status, 403);
  const body = (await resp.json()) as { error?: { code?: string } };
  assert.equal(body.error?.code, 'FORBIDDEN');
});

test('handleSubmitDailyScore enforces date window (+/- 1 UTC day)', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const playerId = 'ch_date_tester_01';
  const token = 'date_tester_secret_token_12345';

  for (const delta of [-5, 3]) {
    const req = new Request('https://api.example.com/v1/daily/score', {
      method: 'POST',
      headers: authHeaders(playerId, token),
      body: JSON.stringify({
        dateKey: todayUtcKey(delta),
        score: 200,
        elapsedMs: 30000,
        nickname: 'Tarihci',
      }),
    });
    const resp = await worker.fetch(req, env, ctx);
    assert.equal(resp.status, 400);
    const body = (await resp.json()) as { error?: { code?: string } };
    assert.equal(body.error?.code, 'INVALID_DATE_WINDOW');
  }

  const okReq = new Request('https://api.example.com/v1/daily/score', {
    method: 'POST',
    headers: authHeaders(playerId, token),
    body: JSON.stringify({
      dateKey: todayUtcKey(0),
      score: 250,
      elapsedMs: 31000,
      nickname: 'Tarihci',
    }),
  });
  const okResp = await worker.fetch(okReq, env, ctx);
  assert.equal(okResp.status, 200);
});

test('handleSubmitDailyScore rejects score above MAX_DAILY_SCORE', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const req = new Request('https://api.example.com/v1/daily/score', {
    method: 'POST',
    headers: authHeaders('ch_score_cap_01', 'score_cap_secret_token_12345'),
    body: JSON.stringify({
      dateKey: todayUtcKey(0),
      score: MAX_DAILY_SCORE + 1,
      elapsedMs: 25000,
      nickname: 'Hileci',
    }),
  });

  const resp = await worker.fetch(req, env, ctx);
  assert.equal(resp.status, 400);
  const body = (await resp.json()) as { error?: { code?: string } };
  assert.equal(body.error?.code, 'INVALID_SCORE');
});

test('leaderboard and weekly league mask other players raw playerId while keeping current player', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const today = todayUtcKey(0);

  const p1 = 'ch_alpha_player_01';
  const p2 = 'ch_beta_player_02';
  await worker.fetch(
    new Request('https://api.example.com/v1/daily/score', {
      method: 'POST',
      headers: authHeaders(p1, 'alpha_secret_token_123456789'),
      body: JSON.stringify({ dateKey: today, score: 250, elapsedMs: 35000, nickname: 'Alfa' }),
    }),
    env,
    ctx,
  );
  await worker.fetch(
    new Request('https://api.example.com/v1/daily/score', {
      method: 'POST',
      headers: authHeaders(p2, 'beta_secret_token_1234567890'),
      body: JSON.stringify({ dateKey: today, score: 200, elapsedMs: 41000, nickname: 'Beta' }),
    }),
    env,
    ctx,
  );

  const lbResp = await worker.fetch(
    new Request(`https://api.example.com/v1/daily/leaderboard?date=${today}&playerId=${p1}`),
    env,
    ctx,
  );
  assert.equal(lbResp.status, 200);
  const lb = (await lbResp.json()) as {
    topEntries: Array<{ playerId: string; isCurrentPlayer: boolean }>;
  };
  assert.equal(lb.topEntries.length, 2);
  const selfLb = lb.topEntries.find((e) => e.isCurrentPlayer);
  const otherLb = lb.topEntries.find((e) => !e.isCurrentPlayer);
  assert.equal(selfLb?.playerId, p1);
  assert.ok(otherLb?.playerId.startsWith('pub_'));
  assert.notEqual(otherLb?.playerId, p2);

  const leagueResp = await worker.fetch(
    new Request(`https://api.example.com/v1/league/weekly?date=${today}&playerId=${p1}`),
    env,
    ctx,
  );
  assert.equal(leagueResp.status, 200);
  const league = (await leagueResp.json()) as {
    entries: Array<{ playerId: string; isCurrentPlayer: boolean }>;
  };
  const selfLg = league.entries.find((e) => e.isCurrentPlayer);
  const otherLg = league.entries.find((e) => !e.isCurrentPlayer);
  assert.equal(selfLg?.playerId, p1);
  assert.ok(otherLg?.playerId.startsWith('pub_'));
  assert.notEqual(otherLg?.playerId, p2);
});

test('DELETE /v1/account verifies token and purges all user tables', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const playerId = 'ch_delete_me_01';
  const token = 'delete_me_secret_token_123456';
  const tokenHash = await sha256Hex(token);
  const now = Date.now();
  const today = todayUtcKey(0);

  await db.batch([
    db
      .prepare(
        'INSERT INTO player_sync (player_id, token_hash, nickname, progress_json, updated_at, created_at) VALUES (?, ?, ?, ?, ?, ?)',
      )
      .bind(playerId, tokenHash, 'Silinecek', '{"coins":50}', now, now),
    db
      .prepare('INSERT INTO player_sessions (token_hash, player_id, created_at) VALUES (?, ?, ?)')
      .bind(tokenHash, playerId, now),
    db
      .prepare(
        'INSERT INTO player_auth_links (provider, provider_sub, player_id, email_hint, linked_at) VALUES (?, ?, ?, ?, ?)',
      )
      .bind('google', 'sub_123', playerId, 'a***@gmail.com', now),
    db
      .prepare('INSERT INTO player_recovery_codes (code_hash, player_id, created_at) VALUES (?, ?, ?)')
      .bind('hash_code_1', playerId, now),
    db
      .prepare(
        'INSERT INTO daily_leaderboard (date_key, player_id, nickname, score, elapsed_ms, updated_at) VALUES (?, ?, ?, ?, ?, ?)',
      )
      .bind(today, playerId, 'Silinecek', 100, 10000, now),
    db
      .prepare(
        'INSERT INTO weekly_league_members (week_key, tier, cohort_id, player_id, nickname, weekly_score, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      )
      .bind('2026-W49', 0, 1, playerId, 'Silinecek', 100, now),
    db
      .prepare(
        'INSERT INTO app_events (player_id, event_name, app_version, platform, props_json, created_at) VALUES (?, ?, ?, ?, ?, ?)',
      )
      .bind(playerId, 'app_open', '4.7.0', 'android', '{}', now),
    db
      .prepare(
        'INSERT INTO app_crashes (player_id, app_version, platform, error_type, message, stack_trace, context, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)',
      )
      .bind(playerId, '4.7.0', 'android', 'Err', 'boom', 'trace', 'ctx', now),
  ]);

  const badResp = await worker.fetch(
    new Request('https://api.example.com/v1/account', {
      method: 'DELETE',
      headers: authHeaders(playerId, 'wrong_token_0000000000000000'),
    }),
    env,
    ctx,
  );
  assert.equal(badResp.status, 403);

  const okResp = await worker.fetch(
    new Request('https://api.example.com/v1/account', {
      method: 'DELETE',
      headers: authHeaders(playerId, token),
    }),
    env,
    ctx,
  );
  assert.equal(okResp.status, 200);
  const body = (await okResp.json()) as { status: string };
  assert.equal(body.status, 'deleted');

  const tables = [
    'player_sync',
    'player_sessions',
    'player_auth_links',
    'player_recovery_codes',
    'daily_leaderboard',
    'weekly_league_members',
    'app_events',
    'app_crashes',
  ];
  for (const tbl of tables) {
    const cnt = await db
      .prepare(`SELECT COUNT(*) AS c FROM ${tbl} WHERE player_id = ?`)
      .bind(playerId)
      .first<{ c: number }>();
    assert.equal(Number(cnt?.c ?? -1), 0, `Expected 0 rows in ${tbl}`);
  }
});

test('rate limiting blocks bursts with 429 across checkRateLimit, telemetry, and restore-code', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);

  const r1 = await checkRateLimit(db, { key: 'unit:test', limit: 2, windowMs: 60000, nowMs: 1000 });
  const r2 = await checkRateLimit(db, { key: 'unit:test', limit: 2, windowMs: 60000, nowMs: 2000 });
  const r3 = await checkRateLimit(db, { key: 'unit:test', limit: 2, windowMs: 60000, nowMs: 3000 });
  assert.equal(r1.allowed, true);
  assert.equal(r2.allowed, true);
  assert.equal(r3.allowed, false);
  assert.ok(r3.retryAfterSec >= 1);

  for (let i = 0; i < 20; i++) {
    const ok = await worker.fetch(
      new Request('https://api.example.com/v1/telemetry/batch', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'CF-Connecting-IP': '203.0.113.10' },
        body: JSON.stringify({ events: [], crashes: [] }),
      }),
      env,
      ctx,
    );
    assert.equal(ok.status, 200);
  }
  const blockedTelemetry = await worker.fetch(
    new Request('https://api.example.com/v1/telemetry/batch', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'CF-Connecting-IP': '203.0.113.10' },
      body: JSON.stringify({ events: [], crashes: [] }),
    }),
    env,
    ctx,
  );
  assert.equal(blockedTelemetry.status, 429);

  for (let i = 0; i < 10; i++) {
    const resp = await worker.fetch(
      new Request('https://api.example.com/v1/auth/restore-code', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', 'CF-Connecting-IP': '203.0.113.20' },
        body: JSON.stringify({ recoveryCode: 'CH-ABCD-EFGH-JKLM' }),
      }),
      env,
      ctx,
    );
    assert.equal(resp.status, 404);
  }
  const blockedRestore = await worker.fetch(
    new Request('https://api.example.com/v1/auth/restore-code', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', 'CF-Connecting-IP': '203.0.113.20' },
      body: JSON.stringify({ recoveryCode: 'CH-ABCD-EFGH-JKLM' }),
    }),
    env,
    ctx,
  );
  assert.equal(blockedRestore.status, 429);
});

test('handleChallengeLanding outputs deep link, og:title, Play Store fallback and App Store markup', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db, { APP_STORE_URL: 'https://apps.apple.com/app/id123456' });
  const resp = handleChallengeLanding('20261204-1-320', env);
  assert.equal(resp.status, 200);
  const html = await resp.text();
  assert.ok(html.includes('cuhela://challenge/20261204-1-320'));
  assert.ok(html.includes('property="og:title"'));
  assert.ok(html.includes('https://play.google.com/store/apps/details?id=com.akarworks.cuhela'));
  assert.ok(html.includes('S.browser_fallback_url='));
  assert.ok(html.includes('encodeURIComponent(playStoreUrl)'));
  assert.ok(html.includes('https://apps.apple.com/app/id123456'));
});

test('handleDuelLanding outputs store fallback redirect scripts for Android & iOS', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const resp = handleDuelLanding('K7M4P9', env);
  assert.equal(resp.status, 200);
  const html = await resp.text();
  assert.ok(html.includes('cuhela://duel/K7M4P9'));
  assert.ok(html.includes('S.browser_fallback_url='));
  assert.ok(html.includes('encodeURIComponent(playStoreUrl)'));
  assert.ok(html.includes('https://play.google.com/store/apps/details?id=com.akarworks.cuhela'));
  assert.ok(html.includes('https://apps.apple.com/tr/search?term=C%C3%BChela'));
  assert.ok(html.includes('visibilitychange'));
});
