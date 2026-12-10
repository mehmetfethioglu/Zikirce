import test from 'node:test';
import assert from 'node:assert/strict';

import worker from '../src/index';
import { isoWeekRange } from '../src/handlers/league';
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

test('weekly league promotes #1 player from prior week and demotes bottom players in tier>=1', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const today = todayUtcKey(0);
  const lastWeekDate = todayUtcKey(-7);
  const prevWeekKey = isoWeekRange(lastWeekDate).weekKey;
  const now = Date.now();

  const winnerId = 'ch_promo_win_01';
  const runnerId = 'ch_promo_run_02';
  await db.batch([
    db
      .prepare(
        'INSERT INTO weekly_league_members (week_key, tier, cohort_id, player_id, nickname, weekly_score, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      )
      .bind(prevWeekKey, 0, 1, winnerId, 'Birinci', 500, now - 10000),
    db
      .prepare(
        'INSERT INTO weekly_league_members (week_key, tier, cohort_id, player_id, nickname, weekly_score, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
      )
      .bind(prevWeekKey, 0, 1, runnerId, 'Ikinci', 100, now - 9000),
  ]);

  const promoResp = await worker.fetch(
    new Request(`https://api.example.com/v1/league/weekly?date=${today}&playerId=${winnerId}`),
    env,
    ctx,
  );
  assert.equal(promoResp.status, 200);
  const promoBody = (await promoResp.json()) as {
    tier: number;
    lastWeekResult: { weekKey: string; outcome: string; rank: number; tier: number } | null;
  };
  assert.equal(promoBody.tier, 1);
  assert.equal(promoBody.lastWeekResult?.outcome, 'promoted');
  assert.equal(promoBody.lastWeekResult?.rank, 1);

  // Now test demotion from tier 1 in a 10-player cohort
  const demotedId = 'ch_demote_p10';
  const stmts: D1PreparedStatement[] = [];
  for (let i = 1; i <= 10; i++) {
    const pid = i === 10 ? demotedId : `ch_demote_p0${i}`;
    stmts.push(
      db
        .prepare(
          'INSERT INTO weekly_league_members (week_key, tier, cohort_id, player_id, nickname, weekly_score, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
        )
        .bind(prevWeekKey, 1, 2, pid, `P${i}`, 1000 - i * 50, now - 5000 + i),
    );
  }
  await db.batch(stmts);

  const demoteResp = await worker.fetch(
    new Request(`https://api.example.com/v1/league/weekly?date=${today}&playerId=${demotedId}`),
    env,
    ctx,
  );
  assert.equal(demoteResp.status, 200);
  const demoteBody = (await demoteResp.json()) as {
    tier: number;
    lastWeekResult: { outcome: string; rank: number; tier: number } | null;
  };
  assert.equal(demoteBody.tier, 0);
  assert.equal(demoteBody.lastWeekResult?.outcome, 'demoted');
  assert.equal(demoteBody.lastWeekResult?.rank, 10);
});

test('weekly league hides stale lastWeekResult older than the immediately preceding week', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const today = todayUtcKey(0);
  const twoWeeksAgoKey = isoWeekRange(todayUtcKey(-14)).weekKey;
  const playerId = 'ch_stale_league_01';

  await db
    .prepare(
      `INSERT INTO weekly_league_tiers
         (player_id, current_tier, last_settled_week, last_outcome, last_rank, updated_at)
       VALUES (?, ?, ?, ?, ?, ?)`,
    )
    .bind(playerId, 2, twoWeeksAgoKey, 'promoted', 1, Date.now() - 100000)
    .run();

  const resp = await worker.fetch(
    new Request(`https://api.example.com/v1/league/weekly?date=${today}&playerId=${playerId}`),
    env,
    ctx,
  );
  assert.equal(resp.status, 200);
  const body = (await resp.json()) as {
    tier: number;
    lastWeekResult: unknown;
  };
  assert.equal(body.tier, 2);
  assert.equal(body.lastWeekResult, null);
});

test('study groups create, join, weekly ranking with PII masking, leave, and account deletion', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const today = todayUtcKey(0);

  const ownerId = 'ch_grp_owner_01';
  const ownerTok = 'owner_group_token_123456789';
  const guestId = 'ch_grp_guest_02';
  const guestTok = 'guest_group_token_123456789';

  await worker.fetch(
    new Request('https://api.example.com/v1/daily/score', {
      method: 'POST',
      headers: authHeaders(ownerId, ownerTok),
      body: JSON.stringify({ dateKey: today, score: 180, elapsedMs: 30000, nickname: 'Hoca' }),
    }),
    env,
    ctx,
  );
  await worker.fetch(
    new Request('https://api.example.com/v1/daily/score', {
      method: 'POST',
      headers: authHeaders(guestId, guestTok),
      body: JSON.stringify({ dateKey: today, score: 260, elapsedMs: 28000, nickname: 'Talebe' }),
    }),
    env,
    ctx,
  );

  const createResp = await worker.fetch(
    new Request('https://api.example.com/v1/groups/create', {
      method: 'POST',
      headers: authHeaders(ownerId, ownerTok),
      body: JSON.stringify({ name: 'Gençlik Halkası', nickname: 'Hoca' }),
    }),
    env,
    ctx,
  );
  assert.equal(createResp.status, 200);
  const created = (await createResp.json()) as { groupCode: string; name: string };
  assert.equal(created.name, 'Gençlik Halkası');
  assert.ok(created.groupCode.length === 6);

  const joinResp = await worker.fetch(
    new Request('https://api.example.com/v1/groups/join', {
      method: 'POST',
      headers: authHeaders(guestId, guestTok),
      body: JSON.stringify({ groupCode: created.groupCode, nickname: 'Talebe' }),
    }),
    env,
    ctx,
  );
  assert.equal(joinResp.status, 200);

  const mineResp = await worker.fetch(
    new Request(`https://api.example.com/v1/groups/mine?date=${today}`, {
      method: 'GET',
      headers: authHeaders(ownerId, ownerTok),
    }),
    env,
    ctx,
  );
  assert.equal(mineResp.status, 200);
  const mine = (await mineResp.json()) as {
    groups: Array<{
      groupCode: string;
      isOwner: boolean;
      entries: Array<{ playerId: string; nickname: string; weeklyScore: number; rank: number; isCurrentPlayer: boolean }>;
    }>;
  };
  assert.equal(mine.groups.length, 1);
  assert.equal(mine.groups[0].isOwner, true);
  assert.equal(mine.groups[0].entries.length, 2);
  assert.equal(mine.groups[0].entries[0].nickname, 'Talebe');
  assert.equal(mine.groups[0].entries[0].weeklyScore, 260);
  assert.ok(mine.groups[0].entries[0].playerId.startsWith('pub_'));
  assert.equal(mine.groups[0].entries[1].playerId, ownerId);

  const leaveResp = await worker.fetch(
    new Request('https://api.example.com/v1/groups/leave', {
      method: 'POST',
      headers: authHeaders(guestId, guestTok),
      body: JSON.stringify({ groupCode: created.groupCode }),
    }),
    env,
    ctx,
  );
  assert.equal(leaveResp.status, 200);

  const delOwner = await worker.fetch(
    new Request('https://api.example.com/v1/account', {
      method: 'DELETE',
      headers: authHeaders(ownerId, ownerTok),
    }),
    env,
    ctx,
  );
  assert.equal(delOwner.status, 200);

  const cnt = await db
    .prepare('SELECT COUNT(*) AS c FROM study_groups WHERE group_code = ?')
    .bind(created.groupCode)
    .first<{ c: number }>();
  assert.equal(Number(cnt?.c ?? -1), 0);
});
