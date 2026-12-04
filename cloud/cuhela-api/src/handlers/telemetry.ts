import { checkRateLimit, rateLimitResponse } from '../rate_limit';
import {
  errorResponse,
  extractClientIp,
  isValidPlayerId,
  jsonResponse,
  logInfo,
} from '../utils';

interface RawEventInput {
  name?: unknown;
  appVersion?: unknown;
  platform?: unknown;
  props?: unknown;
  ts?: unknown;
}

interface RawCrashInput {
  appVersion?: unknown;
  platform?: unknown;
  errorType?: unknown;
  message?: unknown;
  stackTrace?: unknown;
  context?: unknown;
  ts?: unknown;
}

function clampStr(val: unknown, fallback: string, maxLen: number): string {
  if (typeof val !== 'string') return fallback;
  const trimmed = val.trim();
  if (!trimmed) return fallback;
  return trimmed.length > maxLen ? trimmed.slice(0, maxLen) : trimmed;
}

function safePropsJson(raw: unknown): string {
  if (typeof raw !== 'object' || raw === null || Array.isArray(raw)) {
    return '{}';
  }
  try {
    const serialized = JSON.stringify(raw);
    return serialized.length > 1024 ? serialized.slice(0, 1024) : serialized;
  } catch {
    return '{}';
  }
}

export async function handleTelemetryBatch(
  request: Request,
  env: Env,
): Promise<Response> {
  const rl = await checkRateLimit(env.DB, {
    key: `telemetry:${extractClientIp(request)}`,
    limit: 20,
    windowMs: 60_000,
  });
  if (!rl.allowed) {
    return rateLimitResponse(rl.retryAfterSec);
  }

  let body: { events?: unknown; crashes?: unknown };
  try {
    const parsed = await request.json();
    if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) {
      return errorResponse('INVALID_BODY', 'JSON object expected', 400);
    }
    body = parsed as { events?: unknown; crashes?: unknown };
  } catch (err) {
    return errorResponse('INVALID_JSON', `Malformed JSON body: ${String(err)}`, 400);
  }

  const rawPlayerId = request.headers.get('X-Cuhela-Player-Id')?.trim() ?? '';
  const playerId = isValidPlayerId(rawPlayerId) ? rawPlayerId : 'anon';

  const eventsList = Array.isArray(body.events)
    ? (body.events.slice(0, 25) as RawEventInput[])
    : [];
  const crashesList = Array.isArray(body.crashes)
    ? (body.crashes.slice(0, 5) as RawCrashInput[])
    : [];

  const nowMs = Date.now();
  const stmts: D1PreparedStatement[] = [];
  let acceptedEvents = 0;
  let acceptedCrashes = 0;

  for (const ev of eventsList) {
    if (!ev || typeof ev !== 'object') continue;
    const name = clampStr(ev.name, '', 64);
    if (!name) continue;
    const appVersion = clampStr(ev.appVersion, 'unknown', 24);
    const platform = clampStr(ev.platform, 'unknown', 24);
    const propsJson = safePropsJson(ev.props);
    const ts =
      typeof ev.ts === 'number' && Number.isFinite(ev.ts) && ev.ts > 0
        ? Math.trunc(ev.ts)
        : nowMs;

    stmts.push(
      env.DB.prepare(
        `INSERT INTO app_events (player_id, event_name, app_version, platform, props_json, created_at)
         VALUES (?, ?, ?, ?, ?, ?)`,
      ).bind(playerId, name, appVersion, platform, propsJson, ts),
    );
    acceptedEvents += 1;
  }

  for (const cr of crashesList) {
    if (!cr || typeof cr !== 'object') continue;
    const message = clampStr(cr.message, '', 500);
    const errorType = clampStr(cr.errorType, 'Error', 120);
    if (!message && errorType === 'Error') continue;
    const appVersion = clampStr(cr.appVersion, 'unknown', 24);
    const platform = clampStr(cr.platform, 'unknown', 24);
    const stackTrace = clampStr(cr.stackTrace, '', 2000);
    const context = clampStr(cr.context, 'global', 120);
    const ts =
      typeof cr.ts === 'number' && Number.isFinite(cr.ts) && cr.ts > 0
        ? Math.trunc(cr.ts)
        : nowMs;

    stmts.push(
      env.DB.prepare(
        `INSERT INTO app_crashes (player_id, app_version, platform, error_type, message, stack_trace, context, created_at)
         VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      ).bind(playerId, appVersion, platform, errorType, message, stackTrace, context, ts),
    );
    acceptedCrashes += 1;
  }

  if (stmts.length > 0) {
    await env.DB.batch(stmts);
    logInfo('telemetry_batch_stored', {
      playerId,
      acceptedEvents,
      acceptedCrashes,
    });
  }

  return jsonResponse({ ok: true, acceptedEvents, acceptedCrashes });
}
