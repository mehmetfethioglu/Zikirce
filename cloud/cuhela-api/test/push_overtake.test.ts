import test from 'node:test';
import assert from 'node:assert/strict';

import worker from '../src/index';
import {
  OVERTAKE_COOLDOWN_MS,
  buildOvertakeNotification,
  isQuietHours,
  notifyWeeklyTop3Overtakes,
  type PushNotificationPayload,
} from '../src/handlers/push';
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

function todayUtcKey(): string {
  const dt = new Date();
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

test('isQuietHours and buildOvertakeNotification format game-feel messages', () => {
  // 2026-12-11T11:00:00Z = 14:00 TRT (UTC+3) -> daytime
  const dayMs = Date.UTC(2026, 11, 11, 11, 0, 0);
  assert.equal(isQuietHours(dayMs, 180), false);

  // 2026-12-11T20:30:00Z = 23:30 TRT (UTC+3) -> quiet hours
  const nightMs = Date.UTC(2026, 11, 11, 20, 30, 0);
  assert.equal(isQuietHours(nightMs, 180), true);

  const dropOut = buildOvertakeNotification({
    overtakerNickname: 'MertCan',
    newRank: 4,
    scoreGap: 140,
  });
  assert.match(dropOut.title, /İlk 3’ten Düştün/);
  assert.match(dropOut.body, /MertCan.*140 puan/);

  const lostFirst = buildOvertakeNotification({
    overtakerNickname: 'Selim',
    newRank: 2,
    scoreGap: 55,
  });
  assert.match(lostFirst.title, /1\. Sıra El Değiştirdi/);
  assert.match(lostFirst.body, /55 puan/);
});

test('POST /v1/push/register, PUT /v1/push/preferences and DELETE /v1/account lifecycle', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const pid = 'ch_push_player_01';
  const tok = 'push_secret_token_1234567890';
  const fcmTok = 'fcm_device_token_abcdefghijklmnopqrstuvwxyz_12345';

  const regResp = await worker.fetch(
    new Request('https://api.example.com/v1/push/register', {
      method: 'POST',
      headers: authHeaders(pid, tok),
      body: JSON.stringify({
        fcmToken: fcmTok,
        platform: 'android',
        rankAlertsEnabled: true,
        tzOffsetMin: 180,
      }),
    }),
    env,
    ctx,
  );
  assert.equal(regResp.status, 200);
  const regJson = (await regResp.json()) as { ok: boolean; rankAlertsEnabled: boolean };
  assert.equal(regJson.ok, true);
  assert.equal(regJson.rankAlertsEnabled, true);

  const prefResp = await worker.fetch(
    new Request('https://api.example.com/v1/push/preferences', {
      method: 'PUT',
      headers: authHeaders(pid, tok),
      body: JSON.stringify({ rankAlertsEnabled: false, tzOffsetMin: 120 }),
    }),
    env,
    ctx,
  );
  assert.equal(prefResp.status, 200);

  const row = await db
    .prepare('SELECT fcm_token, rank_alerts_enabled, tz_offset_min FROM player_push_tokens WHERE player_id = ?')
    .bind(pid)
    .first<{ fcm_token: string; rank_alerts_enabled: number; tz_offset_min: number }>();
  assert.equal(row?.fcm_token, fcmTok);
  assert.equal(Number(row?.rank_alerts_enabled), 0);
  assert.equal(Number(row?.tz_offset_min), 120);

  const delResp = await worker.fetch(
    new Request('https://api.example.com/v1/account', {
      method: 'DELETE',
      headers: authHeaders(pid, tok),
    }),
    env,
    ctx,
  );
  assert.equal(delResp.status, 200);
  const afterDel = await db
    .prepare('SELECT COUNT(*) AS c FROM player_push_tokens WHERE player_id = ?')
    .bind(pid)
    .first<{ c: number }>();
  assert.equal(Number(afterDel?.c ?? -1), 0);
});

test('notifyWeeklyTop3Overtakes enforces cooldown, quiet hours, opt-out, and UNREGISTERED cleanup', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const dayMs = Date.UTC(2026, 11, 11, 11, 0, 0); // 14:00 TRT
  const nightMs = Date.UTC(2026, 11, 11, 20, 30, 0); // 23:30 TRT

  await db.batch([
    db
      .prepare(
        'INSERT INTO player_push_tokens (player_id, fcm_token, platform, rank_alerts_enabled, tz_offset_min, last_overtake_push_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      )
      .bind('ch_top1', 'tok_top1_valid_1234567890', 'android', 1, 180, 0, dayMs - 5000),
    db
      .prepare(
        'INSERT INTO player_push_tokens (player_id, fcm_token, platform, rank_alerts_enabled, tz_offset_min, last_overtake_push_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      )
      .bind('ch_top2', 'tok_top2_optout_1234567890', 'android', 0, 180, 0, dayMs - 5000),
    db
      .prepare(
        'INSERT INTO player_push_tokens (player_id, fcm_token, platform, rank_alerts_enabled, tz_offset_min, last_overtake_push_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      )
      .bind('ch_top3', 'tok_top3_stale_1234567890', 'ios', 1, 180, 0, dayMs - 5000),
  ]);

  const sentPayloads: Array<{ token: string; payload: PushNotificationPayload }> = [];
  const prevTop = [
    { player_id: 'ch_top1', score: 900 },
    { player_id: 'ch_top2', score: 800 },
    { player_id: 'ch_top3', score: 700 },
  ];
  const nextTop = [
    { player_id: 'ch_overtaker', score: 950 },
    { player_id: 'ch_top1', score: 900 },
    { player_id: 'ch_top2', score: 800 },
  ];

  // Quiet hours -> zero dispatches
  const nightRes = await notifyWeeklyTop3Overtakes(env, {
    prevTop,
    nextTop,
    submitterPlayerId: 'ch_overtaker',
    submitterNickname: 'Atik',
    submitterWeeklyScore: 950,
    nowMs: nightMs,
    dispatchPush: async (_e, tok, p) => {
      sentPayloads.push({ token: tok, payload: p });
      return 'sent';
    },
  });
  assert.equal(nightRes.notified, 0);
  assert.equal(sentPayloads.length, 0);

  // Daytime -> top1 notified, top2 opted out, top3 returns UNREGISTERED & cleaned up
  const dayRes = await notifyWeeklyTop3Overtakes(env, {
    prevTop,
    nextTop,
    submitterPlayerId: 'ch_overtaker',
    submitterNickname: 'Atik',
    submitterWeeklyScore: 950,
    nowMs: dayMs,
    dispatchPush: async (_e, tok, p) => {
      if (tok.includes('stale')) return 'unregistered';
      sentPayloads.push({ token: tok, payload: p });
      return 'sent';
    },
  });
  assert.equal(dayRes.notified, 1);
  assert.equal(dayRes.cleaned, 1);
  assert.equal(sentPayloads[0].payload.newRank, 2);
  assert.match(sentPayloads[0].payload.body, /Atik 50 puan farkla liderliği aldı/);

  const top3Remaining = await db
    .prepare('SELECT COUNT(*) AS c FROM player_push_tokens WHERE player_id = ?')
    .bind('ch_top3')
    .first<{ c: number }>();
  assert.equal(Number(top3Remaining?.c ?? -1), 0);

  // Immediate second overtake within 24h cooldown -> blocked for ch_top1
  const cooldownRes = await notifyWeeklyTop3Overtakes(env, {
    prevTop,
    nextTop,
    submitterPlayerId: 'ch_overtaker',
    submitterNickname: 'Atik2',
    submitterWeeklyScore: 1100,
    nowMs: dayMs + OVERTAKE_COOLDOWN_MS - 10_000,
    dispatchPush: async () => 'sent',
  });
  assert.equal(cooldownRes.notified, 0);
});

test('weekly league endpoint returns updated arena tier name (Acemi Ligi)', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const resp = await worker.fetch(
    new Request(`https://api.example.com/v1/league/weekly?date=${todayUtcKey()}`),
    env,
    ctx,
  );
  assert.equal(resp.status, 200);
  const body = (await resp.json()) as { tierName: string };
  assert.equal(body.tierName, 'Acemi Ligi');
});
