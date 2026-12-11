import { verifyExistingOrBindSession } from '../auth/session';
import { checkRateLimit, rateLimitResponse } from '../rate_limit';
import {
  errorResponse,
  extractAuthHeaders,
  jsonResponse,
  logError,
  logInfo,
  sha256Hex,
} from '../utils';

export const OVERTAKE_COOLDOWN_MS = 24 * 60 * 60 * 1000;
const QUIET_START_MIN = 22 * 60 + 30;
const QUIET_END_MIN = 8 * 60 + 30;

export interface WeeklyTopEntry {
  player_id: string;
  score: number;
}

export interface PushNotificationPayload {
  title: string;
  body: string;
  newRank: number;
}

export type PushDispatchOutcome = 'sent' | 'unregistered' | 'failed' | 'unconfigured';

export type PushDispatcher = (
  env: Env,
  fcmToken: string,
  payload: PushNotificationPayload,
) => Promise<PushDispatchOutcome>;

interface PushTokenRow {
  player_id: string;
  fcm_token: string;
  rank_alerts_enabled: number;
  tz_offset_min: number;
  last_overtake_push_at: number;
}

interface FcmServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

let cachedOAuth: { cacheKey: string; accessToken: string; expiresAtMs: number } | null = null;

export function isQuietHours(nowMs: number, tzOffsetMin: number): boolean {
  const safeOffset = Number.isFinite(tzOffsetMin)
    ? Math.max(-720, Math.min(840, Math.trunc(tzOffsetMin)))
    : 180;
  const totalMin = Math.floor(nowMs / 60_000) + safeOffset;
  const localMin = ((totalMin % 1440) + 1440) % 1440;
  return localMin >= QUIET_START_MIN || localMin < QUIET_END_MIN;
}

export function buildOvertakeNotification(params: {
  overtakerNickname: string;
  newRank: number;
  scoreGap: number;
}): { title: string; body: string } {
  const safeName = params.overtakerNickname.trim() || 'Bir oyuncu';
  const safeGap = Math.max(1, Math.trunc(params.scoreGap));
  if (params.newRank >= 4) {
    return {
      title: 'İlk 3’ten Düştün! 🔥',
      body: `${safeName} seni ${safeGap} puan farkla geçip İlk 3’e girdi. Hemen bir tur atıp yerini geri al!`,
    };
  }
  if (params.newRank === 2) {
    return {
      title: '1. Sıra El Değiştirdi! 🏆',
      body: `${safeName} ${safeGap} puan farkla liderliği aldı. Cevap verip zirveyi geri kap!`,
    };
  }
  return {
    title: 'Sıralamada Geçildin! ⚡',
    body: `${safeName} seni ${safeGap} puan farkla geçip 2. sıraya çıktı. Sıranı geri almaya hazır mısın?`,
  };
}

function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === 'string' ? new TextEncoder().encode(input) : input;
  let binary = '';
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/g, '');
}

function pemToDerBytes(pem: string): Uint8Array {
  const body = pem
    .replace(/\\n/g, '\n')
    .replace(/-----BEGIN [A-Z ]+-----/g, '')
    .replace(/-----END [A-Z ]+-----/g, '')
    .replace(/\s+/g, '');
  const raw = atob(body);
  const out = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) {
    out[i] = raw.charCodeAt(i);
  }
  return out;
}

async function getFcmAccessToken(
  creds: FcmServiceAccount,
  fetchFn: typeof fetch,
): Promise<string> {
  const nowMs = Date.now();
  const cacheKey = `${creds.project_id}:${creds.client_email}`;
  if (
    cachedOAuth &&
    cachedOAuth.cacheKey === cacheKey &&
    nowMs < cachedOAuth.expiresAtMs - 60_000
  ) {
    return cachedOAuth.accessToken;
  }

  const iat = Math.floor(nowMs / 1000);
  const header = base64UrlEncode(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claims = base64UrlEncode(
    JSON.stringify({
      iss: creds.client_email,
      scope: 'https://www.googleapis.com/auth/firebase.messaging',
      aud: 'https://oauth2.googleapis.com/token',
      iat,
      exp: iat + 3600,
    }),
  );
  const unsigned = `${header}.${claims}`;
  const keyBytes = pemToDerBytes(creds.private_key);
  const keyBuffer = keyBytes.buffer.slice(
    keyBytes.byteOffset,
    keyBytes.byteOffset + keyBytes.byteLength,
  ) as ArrayBuffer;
  const cryptoKey = await crypto.subtle.importKey(
    'pkcs8',
    keyBuffer,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sigBuf = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    cryptoKey,
    new TextEncoder().encode(unsigned),
  );
  const assertion = `${unsigned}.${base64UrlEncode(new Uint8Array(sigBuf))}`;

  const tokenResp = await fetchFn('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }).toString(),
  });
  if (!tokenResp.ok) {
    throw new Error(`FCM OAuth failed: HTTP ${tokenResp.status}`);
  }
  const tokenJson = (await tokenResp.json()) as { access_token?: string; expires_in?: number };
  if (!tokenJson.access_token) {
    throw new Error('FCM OAuth response missing access_token');
  }
  cachedOAuth = {
    cacheKey,
    accessToken: tokenJson.access_token,
    expiresAtMs: nowMs + Math.min(3000, Number(tokenJson.expires_in ?? 3000)) * 1000,
  };
  return tokenJson.access_token;
}

export async function sendFcmV1Message(
  env: Env,
  fcmToken: string,
  payload: PushNotificationPayload,
  fetchFn: typeof fetch = fetch,
): Promise<PushDispatchOutcome> {
  const rawCreds = env.FCM_SERVICE_ACCOUNT_JSON?.trim();
  if (!rawCreds) return 'unconfigured';

  let creds: FcmServiceAccount;
  try {
    creds = JSON.parse(rawCreds) as FcmServiceAccount;
    if (!creds.project_id || !creds.client_email || !creds.private_key) {
      return 'unconfigured';
    }
  } catch {
    return 'unconfigured';
  }

  try {
    const accessToken = await getFcmAccessToken(creds, fetchFn);
    const url = `https://fcm.googleapis.com/v1/projects/${encodeURIComponent(creds.project_id)}/messages:send`;
    const resp = await fetchFn(url, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        message: {
          token: fcmToken,
          notification: { title: payload.title, body: payload.body },
          data: {
            type: 'weekly_overtake',
            route: 'leaderboard',
            newRank: String(payload.newRank),
          },
          android: {
            priority: 'HIGH',
            notification: { channel_id: 'cuhela_rank_alerts' },
          },
          apns: {
            payload: { aps: { sound: 'default' } },
          },
        },
      }),
    });

    if (resp.ok) return 'sent';
    const errText = await resp.text();
    if (
      resp.status === 404 ||
      /UNREGISTERED|Requested entity was not found|registration-token-not-registered/i.test(errText)
    ) {
      return 'unregistered';
    }
    logError('fcm_send_rejected', new Error(`HTTP ${resp.status}`), { body: errText.slice(0, 240) });
    return 'failed';
  } catch (err) {
    logError('fcm_send_exception', err);
    return 'failed';
  }
}

export async function fetchWeeklyTop4(
  db: D1Database,
  startKey: string,
  endKey: string,
): Promise<WeeklyTopEntry[]> {
  const res = await db
    .prepare(
      `SELECT d.player_id, SUM(d.score) AS score, MIN(d.updated_at) AS first_ts
       FROM daily_leaderboard d
       WHERE d.date_key >= ? AND d.date_key <= ?
       GROUP BY d.player_id
       ORDER BY score DESC, first_ts ASC
       LIMIT 4`,
    )
    .bind(startKey, endKey)
    .all<{ player_id: string; score: number }>();
  return (res.results ?? []).map((r) => ({
    player_id: r.player_id,
    score: Number(r.score ?? 0),
  }));
}

export async function notifyWeeklyTop3Overtakes(
  env: Env,
  params: {
    prevTop: WeeklyTopEntry[];
    nextTop: WeeklyTopEntry[];
    submitterPlayerId: string;
    submitterNickname: string;
    submitterWeeklyScore: number;
    nowMs?: number;
    dispatchPush?: PushDispatcher;
  },
): Promise<{ notified: number; cleaned: number }> {
  const prevTop3 = params.prevTop.slice(0, 3);
  if (prevTop3.length === 0) return { notified: 0, cleaned: 0 };

  const overtaken: Array<{ playerId: string; oldScore: number; newRank: number }> = [];
  for (let i = 0; i < prevTop3.length; i++) {
    const entry = prevTop3[i];
    if (entry.player_id === params.submitterPlayerId) continue;
    const oldRank = i + 1;
    const nextIdx = params.nextTop.findIndex((r) => r.player_id === entry.player_id);
    const newRank = nextIdx >= 0 ? nextIdx + 1 : 4;
    if (newRank > oldRank) {
      overtaken.push({ playerId: entry.player_id, oldScore: entry.score, newRank });
    }
  }
  if (overtaken.length === 0) return { notified: 0, cleaned: 0 };

  const nowMs = params.nowMs ?? Date.now();
  const dispatcher = params.dispatchPush ?? ((e, tok, p) => sendFcmV1Message(e, tok, p));
  let notified = 0;
  let cleaned = 0;

  for (const target of overtaken) {
    const tokenRow = await env.DB.prepare(
      `SELECT player_id, fcm_token, rank_alerts_enabled, tz_offset_min, last_overtake_push_at
       FROM player_push_tokens
       WHERE player_id = ?`,
    )
      .bind(target.playerId)
      .first<PushTokenRow>();

    if (!tokenRow || Number(tokenRow.rank_alerts_enabled) !== 1) continue;
    if (nowMs - Number(tokenRow.last_overtake_push_at ?? 0) < OVERTAKE_COOLDOWN_MS) continue;
    if (isQuietHours(nowMs, Number(tokenRow.tz_offset_min ?? 180))) continue;

    const msg = buildOvertakeNotification({
      overtakerNickname: params.submitterNickname,
      newRank: target.newRank,
      scoreGap: params.submitterWeeklyScore - target.oldScore,
    });
    const outcome = await dispatcher(env, tokenRow.fcm_token, {
      ...msg,
      newRank: target.newRank,
    });
    if (outcome === 'sent') {
      notified += 1;
      await env.DB.prepare(
        'UPDATE player_push_tokens SET last_overtake_push_at = ? WHERE player_id = ?',
      )
        .bind(nowMs, target.playerId)
        .run();
    } else if (outcome === 'unregistered') {
      cleaned += 1;
      await env.DB.prepare('DELETE FROM player_push_tokens WHERE player_id = ?')
        .bind(target.playerId)
        .run();
    }
  }

  if (notified > 0 || cleaned > 0) {
    logInfo('weekly_overtake_push_processed', { notified, cleaned });
  }
  return { notified, cleaned };
}

async function authorizePushRequest(request: Request, env: Env) {
  const auth = extractAuthHeaders(request);
  if (!auth) {
    return { err: errorResponse('UNAUTHORIZED', 'Missing or invalid player credentials', 401) };
  }
  const rl = await checkRateLimit(env.DB, {
    key: `push:${auth.playerId}`,
    limit: 20,
    windowMs: 60_000,
  });
  if (!rl.allowed) {
    return { err: rateLimitResponse(rl.retryAfterSec) };
  }
  const tokenHash = await sha256Hex(auth.token);
  const authorized = await verifyExistingOrBindSession(env.DB, auth.playerId, tokenHash, {
    bindIfUnclaimed: true,
  });
  if (!authorized) {
    return { err: errorResponse('FORBIDDEN', 'Invalid player token', 403) };
  }
  return { playerId: auth.playerId };
}

export async function handleRegisterPushToken(request: Request, env: Env): Promise<Response> {
  const authRes = await authorizePushRequest(request, env);
  if (authRes.err) return authRes.err;

  let body: { fcmToken?: unknown; platform?: unknown; rankAlertsEnabled?: unknown; tzOffsetMin?: unknown };
  try {
    body = (await request.json()) as typeof body;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const fcmToken = typeof body.fcmToken === 'string' ? body.fcmToken.trim() : '';
  if (fcmToken.length < 20 || fcmToken.length > 4096) {
    return errorResponse('INVALID_FCM_TOKEN', 'Valid fcmToken is required', 400);
  }
  const platform = body.platform === 'ios' ? 'ios' : 'android';
  const rankAlertsEnabled = typeof body.rankAlertsEnabled === 'boolean' ? body.rankAlertsEnabled : true;
  const rawOffset = typeof body.tzOffsetMin === 'number' ? Math.trunc(body.tzOffsetMin) : 180;
  const tzOffsetMin = Math.max(-720, Math.min(840, rawOffset));
  const nowMs = Date.now();

  await env.DB.prepare(
    `INSERT INTO player_push_tokens
       (player_id, fcm_token, platform, rank_alerts_enabled, tz_offset_min, last_overtake_push_at, updated_at)
     VALUES (?, ?, ?, ?, ?, 0, ?)
     ON CONFLICT(player_id) DO UPDATE SET
       fcm_token = excluded.fcm_token,
       platform = excluded.platform,
       rank_alerts_enabled = excluded.rank_alerts_enabled,
       tz_offset_min = excluded.tz_offset_min,
       updated_at = excluded.updated_at`,
  )
    .bind(authRes.playerId, fcmToken, platform, rankAlertsEnabled ? 1 : 0, tzOffsetMin, nowMs)
    .run();

  return jsonResponse({ ok: true, rankAlertsEnabled });
}

export async function handleUpdatePushPreferences(request: Request, env: Env): Promise<Response> {
  const authRes = await authorizePushRequest(request, env);
  if (authRes.err) return authRes.err;

  let body: { rankAlertsEnabled?: unknown; tzOffsetMin?: unknown };
  try {
    body = (await request.json()) as typeof body;
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  if (typeof body.rankAlertsEnabled !== 'boolean') {
    return errorResponse('INVALID_PREFERENCE', 'rankAlertsEnabled boolean is required', 400);
  }
  const enabledInt = body.rankAlertsEnabled ? 1 : 0;
  const nowMs = Date.now();

  if (typeof body.tzOffsetMin === 'number' && Number.isFinite(body.tzOffsetMin)) {
    const tz = Math.max(-720, Math.min(840, Math.trunc(body.tzOffsetMin)));
    await env.DB.prepare(
      'UPDATE player_push_tokens SET rank_alerts_enabled = ?, tz_offset_min = ?, updated_at = ? WHERE player_id = ?',
    )
      .bind(enabledInt, tz, nowMs, authRes.playerId)
      .run();
  } else {
    await env.DB.prepare(
      'UPDATE player_push_tokens SET rank_alerts_enabled = ?, updated_at = ? WHERE player_id = ?',
    )
      .bind(enabledInt, nowMs, authRes.playerId)
      .run();
  }

  return jsonResponse({ ok: true, rankAlertsEnabled: body.rankAlertsEnabled });
}
