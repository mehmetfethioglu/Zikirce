import test from 'node:test';
import assert from 'node:assert/strict';

import { COUNTDOWN_LEAD_MS, DuelRoomCore, WAITING_TTL_MS } from '../src/duel_room';
import {
  handleAppleAppSiteAssociation,
  handleAssetLinks,
  handleDuelLanding,
} from '../src/handlers/challenge_link';

test('DuelRoomCore runs host create -> guest join -> countdown -> playing -> live letter progress -> finished', async () => {
  const core = new DuelRoomCore();
  const t0 = 1_700_000_000_000;

  const created = await core.create({
    roomCode: 'K7M4P9',
    dateKey: '2026-12-05',
    seed: 123456,
    hostPlayerId: 'ch_duel_host_01',
    hostNickname: 'Zeynep',
    nowMs: t0,
  });
  assert.equal(created.status, 'waiting');
  assert.equal(created.players.length, 1);
  assert.equal(created.players[0].nickname, 'Zeynep');
  assert.equal(created.players[0].letter, 'A');

  const joined = await core.join({
    playerId: 'ch_duel_guest_02',
    nickname: 'Ahmet',
    nowMs: t0 + 1000,
  });
  assert.equal(joined.ok, true);
  if (!joined.ok) return;
  assert.equal(joined.snapshot.status, 'countdown');
  assert.equal(joined.snapshot.startsAtMs, t0 + 1000 + COUNTDOWN_LEAD_MS);
  assert.equal(joined.snapshot.players.length, 2);

  // Third distinct player gets 409 ROOM_FULL
  const third = await core.join({
    playerId: 'ch_duel_intruder_03',
    nickname: 'Mehmet',
    nowMs: t0 + 1500,
  });
  assert.equal(third.ok, false);
  if (!third.ok) {
    assert.equal(third.status, 409);
    assert.equal(third.code, 'ROOM_FULL');
  }

  // After countdown completes, status becomes playing and live progress tracks letter/score
  const prog1 = core.updateProgress(
    'ch_duel_host_01',
    {
      activeIndex: 7,
      letter: 'G',
      resolvedCount: 7,
      correctCount: 6,
      score: 105,
      isFinished: false,
    },
    t0 + 6000,
  );
  assert.equal(prog1.ok, true);
  if (!prog1.ok) return;
  assert.equal(prog1.snapshot.status, 'playing');
  assert.equal(prog1.snapshot.players[0].letter, 'G');
  assert.equal(prog1.snapshot.players[0].activeIndex, 7);
  assert.equal(prog1.snapshot.players[0].score, 105);

  // Both finish -> status transitions to finished
  core.updateProgress(
    'ch_duel_host_01',
    { activeIndex: 26, letter: 'Z', resolvedCount: 27, correctCount: 24, score: 340, isFinished: true },
    t0 + 25000,
  );
  const done = core.updateProgress(
    'ch_duel_guest_02',
    { activeIndex: 26, letter: 'Z', resolvedCount: 27, correctCount: 22, score: 310, isFinished: true },
    t0 + 28000,
  );
  assert.equal(done.ok, true);
  if (!done.ok) return;
  assert.equal(done.snapshot.status, 'finished');
});

test('DuelRoomCore expires waiting room after 60s (WAITING_TTL_MS) and rejects late join with 410', async () => {
  const core = new DuelRoomCore();
  const t0 = 1_700_000_000_000;

  const created = await core.create({
    roomCode: 'M8P3Q2',
    dateKey: '2026-12-06',
    seed: 555777,
    hostPlayerId: 'ch_host_exp',
    hostNickname: 'Halil',
    nowMs: t0,
  });
  assert.equal(created.expiresAtMs, t0 + WAITING_TTL_MS);
  assert.equal(core.getState(t0 + WAITING_TTL_MS - 1)?.status, 'waiting');

  const expiredSnap = core.getState(t0 + WAITING_TTL_MS);
  assert.equal(expiredSnap?.status, 'expired');

  const lateJoin = await core.join({
    playerId: 'ch_guest_late',
    nickname: 'Kerem',
    nowMs: t0 + WAITING_TTL_MS + 500,
  });
  assert.equal(lateJoin.ok, false);
  if (!lateJoin.ok) {
    assert.equal(lateJoin.status, 410);
    assert.equal(lateJoin.code, 'ROOM_EXPIRED');
  }
});

test('handleDuelLanding and well-known endpoints render direct app opening markup', async () => {
  const resp = handleDuelLanding('k7m4p9');
  assert.equal(resp.status, 200);
  const html = await resp.text();
  assert.ok(html.includes('cuhela://duel/K7M4P9'));
  assert.ok(html.includes('intent://duel/K7M4P9'));

  const aasa = handleAppleAppSiteAssociation();
  assert.equal(aasa.status, 200);
  const aasaJson = (await aasa.json()) as {
    applinks: { details: Array<{ paths: string[] }> };
  };
  assert.deepEqual(aasaJson.applinks.details[0].paths, ['/d/*', '/c/*']);

  const assetLinks = handleAssetLinks();
  assert.equal(assetLinks.status, 200);
  assert.equal(assetLinks.headers.get('Content-Type'), 'application/json; charset=utf-8');
  const assetJson = (await assetLinks.json()) as Array<{
    target: { package_name: string; sha256_cert_fingerprints?: string[] };
  }>;
  assert.equal(assetJson[0].target.package_name, 'com.akarworks.cuhela');
  const fps = assetJson[0].target.sha256_cert_fingerprints ?? [];
  assert.ok(
    fps.includes('FB:7E:E5:E8:8A:BB:EA:6B:62:E6:21:CE:CA:6C:F2:F6:C1:1A:D5:41:23:5C:5B:1D:0F:F2:62:19:5A:08:B6:AB'),
  );
  assert.ok(
    fps.includes('39:16:3F:FF:AE:14:4D:84:AF:5F:18:B9:11:43:34:2C:6F:06:0F:03:D7:2D:85:AA:30:E8:C5:75:F6:8C:2D:64'),
  );
  assert.ok(
    fps.includes('98:D8:4E:AB:0C:0C:55:B6:39:29:F3:CD:60:BC:54:A5:96:D9:F8:38:5F:4B:89:93:66:8A:C3:88:B3:CD:29:09'),
  );
});
