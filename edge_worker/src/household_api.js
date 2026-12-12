import { extractAppUserId } from './entitlements.js';
import { jsonResponse, safeJsonParse } from './security.js';

const INVITE_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const MAX_PANTRY_ITEMS = 400;
const MAX_SHOPPING_ITEMS = 200;
const MAX_DELETED_TOMBSTONES = 300;

function randomToken(prefix) {
  const bytes = new Uint8Array(10);
  crypto.getRandomValues(bytes);
  const hex = Array.from(bytes, (b) => b.toString(16).padStart(2, '0')).join('');
  return `${prefix}_${hex}`;
}

export function generateInviteCode(length = 6) {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  let out = '';
  for (let i = 0; i < length; i++) {
    out += INVITE_ALPHABET[bytes[i] % INVITE_ALPHABET.length];
  }
  return out;
}

function emptySnapshot() {
  return {
    pantry: [],
    shopping: [],
    deletedPantryTags: [],
    deletedShoppingTags: [],
  };
}

function sanitizeSnapshot(raw) {
  const obj = raw && typeof raw === 'object' ? raw : emptySnapshot();
  const pantry = Array.isArray(obj.pantry) ? obj.pantry.slice(0, MAX_PANTRY_ITEMS) : [];
  const shopping = Array.isArray(obj.shopping) ? obj.shopping.slice(0, MAX_SHOPPING_ITEMS) : [];
  const deletedPantryTags = Array.isArray(obj.deletedPantryTags)
    ? obj.deletedPantryTags.slice(0, MAX_DELETED_TOMBSTONES)
    : [];
  const deletedShoppingTags = Array.isArray(obj.deletedShoppingTags)
    ? obj.deletedShoppingTags.slice(0, MAX_DELETED_TOMBSTONES)
    : [];
  return { pantry, shopping, deletedPantryTags, deletedShoppingTags };
}

function toTimestamp(item) {
  if (!item || typeof item !== 'object') return 0;
  const val = Number(item.updated_at ?? item.deleted_at ?? item.added_at ?? 0);
  return Number.isFinite(val) ? val : 0;
}

function normalizeTag(item) {
  if (!item || typeof item !== 'object') return '';
  const tag = typeof item.normalized_tag === 'string'
    ? item.normalized_tag
    : (typeof item.tag === 'string' ? item.tag : '');
  return tag.trim().toLowerCase().slice(0, 80);
}

function mergeByTagLww(serverItems, clientItems, serverDeletes, clientDeletes, cap) {
  const deletes = new Map();
  for (const d of [...serverDeletes, ...clientDeletes]) {
    const tag = normalizeTag(d);
    if (!tag) continue;
    const ts = toTimestamp(d);
    if (!deletes.has(tag) || ts > deletes.get(tag).deleted_at) {
      deletes.set(tag, { normalized_tag: tag, deleted_at: ts });
    }
  }

  const merged = new Map();
  for (const raw of [...serverItems, ...clientItems]) {
    const tag = normalizeTag(raw);
    if (!tag) continue;
    const itemTs = toTimestamp(raw);
    const del = deletes.get(tag);
    if (del && del.deleted_at >= itemTs) continue;
    const prev = merged.get(tag);
    if (!prev || itemTs >= toTimestamp(prev)) {
      merged.set(tag, {
        ...raw,
        normalized_tag: tag,
        updated_at: itemTs,
      });
    }
  }

  const items = Array.from(merged.values()).slice(0, cap);
  const tombstones = Array.from(deletes.values()).slice(0, MAX_DELETED_TOMBSTONES);
  return { items, tombstones };
}

export function mergeHouseholdSnapshots(serverSnapRaw, clientSnapRaw) {
  const server = sanitizeSnapshot(serverSnapRaw);
  const client = sanitizeSnapshot(clientSnapRaw);

  const pantryMerged = mergeByTagLww(
    server.pantry,
    client.pantry,
    server.deletedPantryTags,
    client.deletedPantryTags,
    MAX_PANTRY_ITEMS,
  );
  const shoppingMerged = mergeByTagLww(
    server.shopping,
    client.shopping,
    server.deletedShoppingTags,
    client.deletedShoppingTags,
    MAX_SHOPPING_ITEMS,
  );

  return {
    pantry: pantryMerged.items,
    shopping: shoppingMerged.items,
    deletedPantryTags: pantryMerged.tombstones,
    deletedShoppingTags: shoppingMerged.tombstones,
  };
}

async function fetchMembers(db, householdId) {
  const res = await db
    .prepare(
      'SELECT app_user_id, display_name, role, joined_at FROM household_members WHERE household_id = ? ORDER BY joined_at ASC',
    )
    .bind(householdId)
    .all();
  return res?.results ?? [];
}

function formatHouseholdResponse(row, members, snapshot) {
  return {
    household: {
      household_id: row.id,
      invite_code: row.invite_code,
      name: row.name,
      owner_user_id: row.owner_user_id,
      revision: Number(row.revision) || 1,
      updated_at: Number(row.updated_at) || Date.now(),
    },
    members,
    snapshot,
  };
}

export async function handleHouseholdCreate(request, env, corsHeaders, rawBody) {
  if (!env.RECIPES_DB) {
    return jsonResponse({ error: 'Database unavailable' }, 503, corsHeaders);
  }
  const appUserId = extractAppUserId(request);
  if (!appUserId) {
    return jsonResponse({ error: 'Missing X-Kilerce-User-Id header' }, 400, corsHeaders);
  }
  const body = safeJsonParse(rawBody) || {};
  const name = typeof body.name === 'string' && body.name.trim()
    ? body.name.trim().slice(0, 60)
    : 'Bizim Mutfak';
  const displayName = typeof body.display_name === 'string' && body.display_name.trim()
    ? body.display_name.trim().slice(0, 40)
    : 'Ev Sahibi';

  const now = Date.now();
  const householdId = randomToken('hh');
  let inviteCode = generateInviteCode(6);

  for (let i = 0; i < 4; i++) {
    const exists = await env.RECIPES_DB
      .prepare('SELECT id FROM households WHERE invite_code = ? LIMIT 1')
      .bind(inviteCode)
      .first();
    if (!exists) break;
    inviteCode = generateInviteCode(6);
  }

  const initialSnap = body.snapshot
    ? mergeHouseholdSnapshots(emptySnapshot(), body.snapshot)
    : emptySnapshot();
  const snapshotJson = JSON.stringify(initialSnap);

  await env.RECIPES_DB
    .prepare(
      'INSERT INTO households (id, invite_code, name, owner_user_id, revision, snapshot_json, created_at, updated_at) VALUES (?, ?, ?, ?, 1, ?, ?, ?)',
    )
    .bind(householdId, inviteCode, name, appUserId, snapshotJson, now, now)
    .run();

  await env.RECIPES_DB
    .prepare(
      "INSERT OR REPLACE INTO household_members (household_id, app_user_id, display_name, role, joined_at) VALUES (?, ?, ?, 'owner', ?)",
    )
    .bind(householdId, appUserId, displayName, now)
    .run();

  const members = await fetchMembers(env.RECIPES_DB, householdId);
  return jsonResponse(
    formatHouseholdResponse(
      {
        id: householdId,
        invite_code: inviteCode,
        name,
        owner_user_id: appUserId,
        revision: 1,
        updated_at: now,
      },
      members,
      initialSnap,
    ),
    200,
    corsHeaders,
  );
}

export async function handleHouseholdJoin(request, env, corsHeaders, rawBody) {
  if (!env.RECIPES_DB) {
    return jsonResponse({ error: 'Database unavailable' }, 503, corsHeaders);
  }
  const appUserId = extractAppUserId(request);
  if (!appUserId) {
    return jsonResponse({ error: 'Missing X-Kilerce-User-Id header' }, 400, corsHeaders);
  }
  const body = safeJsonParse(rawBody);
  if (!body) {
    return jsonResponse({ error: 'Invalid JSON body' }, 400, corsHeaders);
  }

  const inviteCode = typeof body.invite_code === 'string'
    ? body.invite_code.trim().toUpperCase().slice(0, 12)
    : '';
  if (!inviteCode) {
    return jsonResponse({ error: 'Missing invite_code' }, 400, corsHeaders);
  }

  const row = await env.RECIPES_DB
    .prepare('SELECT * FROM households WHERE invite_code = ? LIMIT 1')
    .bind(inviteCode)
    .first();
  if (!row) {
    return jsonResponse({ error: 'HOUSEHOLD_NOT_FOUND', message: 'Bu davet koduna ait bir ev bulunamadı.' }, 404, corsHeaders);
  }

  const displayName = typeof body.display_name === 'string' && body.display_name.trim()
    ? body.display_name.trim().slice(0, 40)
    : 'Ev Üyesi';
  const now = Date.now();
  const role = row.owner_user_id === appUserId ? 'owner' : 'member';

  await env.RECIPES_DB
    .prepare(
      'INSERT OR REPLACE INTO household_members (household_id, app_user_id, display_name, role, joined_at) VALUES (?, ?, ?, ?, ?)',
    )
    .bind(row.id, appUserId, displayName, role, now)
    .run();

  const existingSnap = sanitizeSnapshot(safeJsonParse(row.snapshot_json));
  const members = await fetchMembers(env.RECIPES_DB, row.id);
  return jsonResponse(formatHouseholdResponse(row, members, existingSnap), 200, corsHeaders);
}

export async function handleHouseholdLeave(request, env, corsHeaders, rawBody) {
  if (!env.RECIPES_DB) {
    return jsonResponse({ error: 'Database unavailable' }, 503, corsHeaders);
  }
  const appUserId = extractAppUserId(request);
  if (!appUserId) {
    return jsonResponse({ error: 'Missing X-Kilerce-User-Id header' }, 400, corsHeaders);
  }
  const body = safeJsonParse(rawBody);
  const householdId = typeof body?.household_id === 'string' ? body.household_id.trim() : '';
  if (!householdId) {
    return jsonResponse({ error: 'Missing household_id' }, 400, corsHeaders);
  }

  await env.RECIPES_DB
    .prepare('DELETE FROM household_members WHERE household_id = ? AND app_user_id = ?')
    .bind(householdId, appUserId)
    .run();

  return jsonResponse({ ok: true, household_id: householdId }, 200, corsHeaders);
}

export async function handleHouseholdState(request, env, corsHeaders) {
  if (!env.RECIPES_DB) {
    return jsonResponse({ error: 'Database unavailable' }, 503, corsHeaders);
  }
  const appUserId = extractAppUserId(request);
  if (!appUserId) {
    return jsonResponse({ error: 'Missing X-Kilerce-User-Id header' }, 400, corsHeaders);
  }
  const url = new URL(request.url);
  const householdId = (url.searchParams.get('household_id') || '').trim();
  if (!householdId) {
    return jsonResponse({ error: 'Missing household_id' }, 400, corsHeaders);
  }

  const membership = await env.RECIPES_DB
    .prepare('SELECT app_user_id FROM household_members WHERE household_id = ? AND app_user_id = ? LIMIT 1')
    .bind(householdId, appUserId)
    .first();
  if (!membership) {
    return jsonResponse({ error: 'NOT_A_MEMBER', message: 'Bu eve erişim yetkiniz bulunmuyor.' }, 403, corsHeaders);
  }

  const row = await env.RECIPES_DB
    .prepare('SELECT * FROM households WHERE id = ? LIMIT 1')
    .bind(householdId)
    .first();
  if (!row) {
    return jsonResponse({ error: 'HOUSEHOLD_NOT_FOUND' }, 404, corsHeaders);
  }

  const snapshot = sanitizeSnapshot(safeJsonParse(row.snapshot_json));
  const members = await fetchMembers(env.RECIPES_DB, householdId);
  return jsonResponse(formatHouseholdResponse(row, members, snapshot), 200, corsHeaders);
}

export async function handleHouseholdSync(request, env, corsHeaders, rawBody) {
  if (!env.RECIPES_DB) {
    return jsonResponse({ error: 'Database unavailable' }, 503, corsHeaders);
  }
  const appUserId = extractAppUserId(request);
  if (!appUserId) {
    return jsonResponse({ error: 'Missing X-Kilerce-User-Id header' }, 400, corsHeaders);
  }
  const body = safeJsonParse(rawBody);
  if (!body || typeof body.household_id !== 'string' || !body.household_id.trim()) {
    return jsonResponse({ error: 'Missing household_id' }, 400, corsHeaders);
  }

  const householdId = body.household_id.trim();
  const membership = await env.RECIPES_DB
    .prepare('SELECT app_user_id FROM household_members WHERE household_id = ? AND app_user_id = ? LIMIT 1')
    .bind(householdId, appUserId)
    .first();
  if (!membership) {
    return jsonResponse({ error: 'NOT_A_MEMBER', message: 'Bu eve erişim yetkiniz bulunmuyor.' }, 403, corsHeaders);
  }

  const row = await env.RECIPES_DB
    .prepare('SELECT * FROM households WHERE id = ? LIMIT 1')
    .bind(householdId)
    .first();
  if (!row) {
    return jsonResponse({ error: 'HOUSEHOLD_NOT_FOUND' }, 404, corsHeaders);
  }

  const serverSnap = sanitizeSnapshot(safeJsonParse(row.snapshot_json));
  const merged = mergeHouseholdSnapshots(serverSnap, body.snapshot);
  const nextRevision = (Number(row.revision) || 1) + 1;
  const now = Date.now();

  await env.RECIPES_DB
    .prepare('UPDATE households SET revision = ?, snapshot_json = ?, updated_at = ? WHERE id = ?')
    .bind(nextRevision, JSON.stringify(merged), now, householdId)
    .run();

  const members = await fetchMembers(env.RECIPES_DB, householdId);
  return jsonResponse(
    formatHouseholdResponse(
      { ...row, revision: nextRevision, updated_at: now },
      members,
      merged,
    ),
    200,
    corsHeaders,
  );
}
