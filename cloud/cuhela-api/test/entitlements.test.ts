import test from 'node:test';
import assert from 'node:assert/strict';

import worker from '../src/index';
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

function authHeaders(playerId: string, token: string): Record<string, string> {
  return {
    'Content-Type': 'application/json',
    'X-Cuhela-Player-Id': playerId,
    'X-Cuhela-Token': token,
  };
}

test('POST /v1/entitlement/verify activates monthly Plus with +30d expiresAt and GET returns active', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const playerId = 'ch_plus_monthly_01';
  const token = 'monthly_secret_token_123456789';

  const before = Date.now();
  const verifyResp = await worker.fetch(
    new Request('https://api.example.com/v1/entitlement/verify', {
      method: 'POST',
      headers: authHeaders(playerId, token),
      body: JSON.stringify({
        sku: 'cuhela_plus_monthly',
        platform: 'android',
        verificationData: 'gp_receipt_token_abc123',
      }),
    }),
    env,
    ctx,
  );
  assert.equal(verifyResp.status, 200);
  const verified = (await verifyResp.json()) as {
    isPlusActive: boolean;
    activePlanId: string | null;
    expiresAt: number | null;
  };
  assert.equal(verified.isPlusActive, true);
  assert.equal(verified.activePlanId, 'cuhela_plus_monthly');
  assert.ok(verified.expiresAt !== null);
  assert.ok(verified.expiresAt >= before + 29 * 86400000);

  const getResp = await worker.fetch(
    new Request('https://api.example.com/v1/entitlement', {
      method: 'GET',
      headers: authHeaders(playerId, token),
    }),
    env,
    ctx,
  );
  assert.equal(getResp.status, 200);
  const fetched = (await getResp.json()) as {
    isPlusActive: boolean;
    activePlanId: string | null;
  };
  assert.equal(fetched.isPlusActive, true);
  assert.equal(fetched.activePlanId, 'cuhela_plus_monthly');
});

test('GET /v1/entitlement expires past-due subscriptions and keeps lifetime active', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const now = Date.now();

  const expiredId = 'ch_plus_expired_01';
  const expiredToken = 'expired_secret_token_123456789';
  const expiredHash = await sha256Hex(expiredToken);
  await db.batch([
    db
      .prepare('INSERT INTO player_sessions (token_hash, player_id, created_at) VALUES (?, ?, ?)')
      .bind(expiredHash, expiredId, now),
    db
      .prepare(
        `INSERT INTO player_entitlements
         (player_id, plan_id, platform, purchase_token_hash, is_active, expires_at, verified_source, updated_at)
         VALUES (?, ?, ?, ?, 1, ?, 'store_receipt_pending', ?)`,
      )
      .bind(expiredId, 'cuhela_plus_monthly', 'ios', 'tok_hash', now - 10000, now - 50000),
  ]);

  const expiredResp = await worker.fetch(
    new Request('https://api.example.com/v1/entitlement', {
      method: 'GET',
      headers: authHeaders(expiredId, expiredToken),
    }),
    env,
    ctx,
  );
  assert.equal(expiredResp.status, 200);
  const expiredBody = (await expiredResp.json()) as {
    isPlusActive: boolean;
    activePlanId: string | null;
  };
  assert.equal(expiredBody.isPlusActive, false);
  assert.equal(expiredBody.activePlanId, null);

  const lifeId = 'ch_plus_life_01';
  const lifeToken = 'lifetime_secret_token_12345678';
  const lifeVerify = await worker.fetch(
    new Request('https://api.example.com/v1/entitlement/verify', {
      method: 'POST',
      headers: authHeaders(lifeId, lifeToken),
      body: JSON.stringify({
        sku: 'cuhela_plus_lifetime',
        platform: 'ios',
        verificationData: 'app_store_receipt_xyz999',
      }),
    }),
    env,
    ctx,
  );
  assert.equal(lifeVerify.status, 200);
  const lifeBody = (await lifeVerify.json()) as {
    isPlusActive: boolean;
    expiresAt: number | null;
  };
  assert.equal(lifeBody.isPlusActive, true);
  assert.equal(lifeBody.expiresAt, null);
});

test('entitlement endpoints reject invalid sku (400), wrong token (403), and purge on DELETE /v1/account', async () => {
  const db = createTestD1Database();
  const env = createTestEnv(db);
  const playerId = 'ch_ent_guard_01';
  const token = 'guard_secret_token_1234567890';

  const badSku = await worker.fetch(
    new Request('https://api.example.com/v1/entitlement/verify', {
      method: 'POST',
      headers: authHeaders(playerId, token),
      body: JSON.stringify({
        sku: 'cuhela_akce_500',
        platform: 'android',
        verificationData: 'consumable_tok_123',
      }),
    }),
    env,
    ctx,
  );
  assert.equal(badSku.status, 400);

  const ok = await worker.fetch(
    new Request('https://api.example.com/v1/entitlement/verify', {
      method: 'POST',
      headers: authHeaders(playerId, token),
      body: JSON.stringify({
        sku: 'cuhela_plus_yearly',
        platform: 'android',
        verificationData: 'yearly_tok_123456',
      }),
    }),
    env,
    ctx,
  );
  assert.equal(ok.status, 200);

  const wrongToken = await worker.fetch(
    new Request('https://api.example.com/v1/entitlement', {
      method: 'GET',
      headers: authHeaders(playerId, 'forged_token_00000000000000000'),
    }),
    env,
    ctx,
  );
  assert.equal(wrongToken.status, 403);

  const delResp = await worker.fetch(
    new Request('https://api.example.com/v1/account', {
      method: 'DELETE',
      headers: authHeaders(playerId, token),
    }),
    env,
    ctx,
  );
  assert.equal(delResp.status, 200);

  const cnt = await db
    .prepare('SELECT COUNT(*) AS c FROM player_entitlements WHERE player_id = ?')
    .bind(playerId)
    .first<{ c: number }>();
  assert.equal(Number(cnt?.c ?? -1), 0);
});
