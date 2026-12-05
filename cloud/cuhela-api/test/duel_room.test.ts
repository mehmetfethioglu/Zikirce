import test from 'node:test';
import assert from 'node:assert/strict';

import { COUNTDOWN_LEAD_MS, DuelRoomCore } from '../src/duel_room';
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
});
