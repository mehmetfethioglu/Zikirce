import { sha256Hex, timingSafeEqualHex } from '../utils';

export interface LinkedProviderInfo {
  provider: string;
  emailHint: string | null;
  linkedAt: number;
}

const RECOVERY_ALPHABET = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const MAX_DEVICE_SESSIONS = 10;

export async function verifyPlayerSession(
  db: D1Database,
  playerId: string,
  tokenHash: string,
  primaryTokenHash?: string,
): Promise<boolean> {
  if (primaryTokenHash && timingSafeEqualHex(primaryTokenHash, tokenHash)) {
    return true;
  }

  if (!primaryTokenHash) {
    const syncRow = await db
      .prepare('SELECT token_hash FROM player_sync WHERE player_id = ?')
      .bind(playerId)
      .first<{ token_hash: string }>();
    if (syncRow && timingSafeEqualHex(syncRow.token_hash, tokenHash)) {
      return true;
    }
  }

  const sessionRow = await db
    .prepare('SELECT token_hash FROM player_sessions WHERE player_id = ? AND token_hash = ?')
    .bind(playerId, tokenHash)
    .first<{ token_hash: string }>();

  return sessionRow !== null && timingSafeEqualHex(sessionRow.token_hash, tokenHash);
}

export async function verifyExistingOrBindSession(
  db: D1Database,
  playerId: string,
  tokenHash: string,
  options: { bindIfUnclaimed?: boolean } = {},
): Promise<boolean> {
  const syncRow = await db
    .prepare('SELECT token_hash FROM player_sync WHERE player_id = ?')
    .bind(playerId)
    .first<{ token_hash: string }>();
  if (syncRow) {
    return verifyPlayerSession(db, playerId, tokenHash, syncRow.token_hash);
  }

  const anySession = await db
    .prepare('SELECT 1 AS hit FROM player_sessions WHERE player_id = ? LIMIT 1')
    .bind(playerId)
    .first<{ hit: number }>();
  if (anySession) {
    return verifyPlayerSession(db, playerId, tokenHash);
  }

  if (options.bindIfUnclaimed) {
    await db
      .prepare(
        'INSERT OR IGNORE INTO player_sessions (token_hash, player_id, created_at) VALUES (?, ?, ?)',
      )
      .bind(tokenHash, playerId, Date.now())
      .run();
  }
  return true;
}

export async function issueDeviceSession(
  db: D1Database,
  playerId: string,
): Promise<string> {
  const bytes = new Uint8Array(24);
  crypto.getRandomValues(bytes);
  const secretToken = Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
  const tokenHash = await sha256Hex(secretToken);
  const nowMs = Date.now();

  await db
    .prepare('INSERT INTO player_sessions (token_hash, player_id, created_at) VALUES (?, ?, ?)')
    .bind(tokenHash, playerId, nowMs)
    .run();

  await db
    .prepare(
      `DELETE FROM player_sessions
       WHERE player_id = ?
         AND token_hash NOT IN (
           SELECT token_hash FROM player_sessions
           WHERE player_id = ?
           ORDER BY created_at DESC
           LIMIT ?
         )`,
    )
    .bind(playerId, playerId, MAX_DEVICE_SESSIONS)
    .run();

  return secretToken;
}

export function generateRecoveryCode(): string {
  const bytes = new Uint8Array(12);
  crypto.getRandomValues(bytes);
  let body = '';
  for (let i = 0; i < 12; i++) {
    body += RECOVERY_ALPHABET[bytes[i] % RECOVERY_ALPHABET.length];
  }
  return `CH-${body.slice(0, 4)}-${body.slice(4, 8)}-${body.slice(8, 12)}`;
}

export function normalizeRecoveryCode(raw: string): string | null {
  const cleaned = raw.toUpperCase().replace(/[^A-Z0-9]/g, '');
  let body: string;
  if (cleaned.length === 14 && cleaned.startsWith('CH')) {
    body = cleaned.slice(2);
  } else if (cleaned.length === 12) {
    body = cleaned;
  } else {
    return null;
  }

  for (const ch of body) {
    if (!RECOVERY_ALPHABET.includes(ch)) {
      return null;
    }
  }
  return `CH-${body.slice(0, 4)}-${body.slice(4, 8)}-${body.slice(8, 12)}`;
}

export async function getLinkedProviders(
  db: D1Database,
  playerId: string,
): Promise<LinkedProviderInfo[]> {
  const res = await db
    .prepare(
      `SELECT provider, email_hint, linked_at
       FROM player_auth_links
       WHERE player_id = ?
       ORDER BY linked_at ASC`,
    )
    .bind(playerId)
    .all<{ provider: string; email_hint: string | null; linked_at: number }>();

  return (res.results ?? []).map((row) => ({
    provider: row.provider,
    emailHint: row.email_hint,
    linkedAt: row.linked_at,
  }));
}
