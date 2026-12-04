import { verifyExistingOrBindSession } from '../auth/session';
import { checkRateLimit, rateLimitResponse } from '../rate_limit';
import {
  errorResponse,
  extractAuthHeaders,
  jsonResponse,
  logInfo,
  sha256Hex,
} from '../utils';

const DAY_MS = 86400000;

const PLAN_DURATIONS_MS: Record<string, number | null> = {
  cuhela_plus_monthly: 30 * DAY_MS,
  cuhela_plus_yearly: 365 * DAY_MS,
  cuhela_plus_lifetime: null,
};

interface EntitlementRow {
  player_id: string;
  plan_id: string;
  platform: string;
  is_active: number;
  expires_at: number | null;
  verified_source: string;
  updated_at: number;
}

interface VerifyEntitlementBody {
  sku?: unknown;
  platform?: unknown;
  verificationData?: unknown;
}

export async function handleGetEntitlement(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const tokenHash = await sha256Hex(auth.token);
  const authorized = await verifyExistingOrBindSession(env.DB, auth.playerId, tokenHash);
  if (!authorized) {
    return errorResponse('FORBIDDEN', 'Invalid player token', 403);
  }

  const row = await env.DB.prepare(
    `SELECT player_id, plan_id, platform, is_active, expires_at, verified_source, updated_at
     FROM player_entitlements
     WHERE player_id = ?`,
  )
    .bind(auth.playerId)
    .first<EntitlementRow>();

  if (!row) {
    return jsonResponse({
      isPlusActive: false,
      activePlanId: null,
      expiresAt: null,
      verifiedSource: 'none',
    });
  }

  const nowMs = Date.now();
  const expiresAt = row.expires_at === null ? null : Number(row.expires_at);
  if (expiresAt !== null && expiresAt <= nowMs) {
    if (Number(row.is_active) !== 0) {
      await env.DB.prepare(
        'UPDATE player_entitlements SET is_active = 0, updated_at = ? WHERE player_id = ?',
      )
        .bind(nowMs, auth.playerId)
        .run();
    }
    return jsonResponse({
      isPlusActive: false,
      activePlanId: null,
      expiresAt,
      verifiedSource: row.verified_source,
      updatedAt: Number(row.updated_at),
    });
  }

  const isActive = Number(row.is_active) === 1;
  return jsonResponse({
    isPlusActive: isActive,
    activePlanId: isActive ? row.plan_id : null,
    expiresAt,
    verifiedSource: row.verified_source,
    updatedAt: Number(row.updated_at),
  });
}

export async function handleVerifyEntitlement(
  request: Request,
  env: Env,
): Promise<Response> {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401);
  }

  const rl = await checkRateLimit(env.DB, {
    key: `entitlement:${auth.playerId}`,
    limit: 10,
    windowMs: 300_000,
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

  let body: VerifyEntitlementBody;
  try {
    const parsed = await request.json();
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed as VerifyEntitlementBody;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const sku = typeof body.sku === 'string' ? body.sku.trim() : '';
  const platform = typeof body.platform === 'string' ? body.platform.trim().toLowerCase() : '';
  const verificationData =
    typeof body.verificationData === 'string' ? body.verificationData.trim() : '';

  if (
    !Object.prototype.hasOwnProperty.call(PLAN_DURATIONS_MS, sku) ||
    (platform !== 'android' && platform !== 'ios') ||
    verificationData.length < 4
  ) {
    return errorResponse(
      'INVALID_ENTITLEMENT',
      'Valid Plus sku, platform (android|ios), and verificationData are required',
      400,
    );
  }

  const durationMs = PLAN_DURATIONS_MS[sku];
  const nowMs = Date.now();
  const expiresAt = durationMs === null ? null : nowMs + durationMs;
  const purchaseTokenHash = await sha256Hex(verificationData);
  const verifiedSource = 'store_receipt_pending';

  await env.DB.prepare(
    `INSERT INTO player_entitlements
       (player_id, plan_id, platform, purchase_token_hash, is_active, expires_at, verified_source, updated_at)
     VALUES (?, ?, ?, ?, 1, ?, ?, ?)
     ON CONFLICT(player_id) DO UPDATE SET
       plan_id = excluded.plan_id,
       platform = excluded.platform,
       purchase_token_hash = excluded.purchase_token_hash,
       is_active = 1,
       expires_at = excluded.expires_at,
       verified_source = excluded.verified_source,
       updated_at = excluded.updated_at`,
  )
    .bind(
      auth.playerId,
      sku,
      platform,
      purchaseTokenHash,
      expiresAt,
      verifiedSource,
      nowMs,
    )
    .run();

  logInfo('entitlement_verified', {
    playerId: auth.playerId,
    sku,
    platform,
    expiresAt,
  });

  return jsonResponse({
    isPlusActive: true,
    activePlanId: sku,
    expiresAt,
    verifiedSource,
    updatedAt: nowMs,
  });
}
