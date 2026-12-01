export type OAuthProvider = 'google' | 'apple';

export interface VerifiedOidcClaims {
  provider: OAuthProvider;
  sub: string;
  emailHint: string | null;
}

export class OidcVerificationError extends Error {
  constructor(
    public readonly code: string,
    message: string,
    public readonly status: number,
  ) {
    super(message);
  }
}

interface JwkEntry extends JsonWebKey {
  kid?: string;
}

interface JwtHeader {
  alg?: string;
  kid?: string;
}

interface JwtPayload {
  iss?: string;
  aud?: string | string[];
  sub?: string;
  exp?: number;
  email?: string;
}

const JWKS_URLS: Record<OAuthProvider, string> = {
  google: 'https://www.googleapis.com/oauth2/v3/certs',
  apple: 'https://appleid.apple.com/auth/keys',
};

const VALID_ISSUERS: Record<OAuthProvider, readonly string[]> = {
  google: ['https://accounts.google.com', 'accounts.google.com'],
  apple: ['https://appleid.apple.com'],
};

const JWKS_TTL_MS = 60 * 60 * 1000;
const jwksCache = new Map<OAuthProvider, { keys: JwkEntry[]; fetchedAt: number }>();

function decodeBase64Url(segment: string): Uint8Array {
  const padded = segment.replace(/-/g, '+').replace(/_/g, '/');
  const padLen = (4 - (padded.length % 4)) % 4;
  const base64 = padded + '='.repeat(padLen);
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

function parseJsonSegment<T>(segment: string): T {
  const bytes = decodeBase64Url(segment);
  const text = new TextDecoder().decode(bytes);
  return JSON.parse(text) as T;
}

async function fetchJwks(provider: OAuthProvider, forceRefresh: boolean): Promise<JwkEntry[]> {
  const cached = jwksCache.get(provider);
  if (!forceRefresh && cached && Date.now() - cached.fetchedAt < JWKS_TTL_MS) {
    return cached.keys;
  }

  const resp = await fetch(JWKS_URLS[provider]);
  if (!resp.ok) {
    throw new OidcVerificationError('JWKS_UNAVAILABLE', `Failed to fetch ${provider} keys`, 502);
  }
  const body = (await resp.json()) as { keys?: JwkEntry[] };
  const keys = Array.isArray(body.keys) ? body.keys : [];
  if (keys.length === 0) {
    throw new OidcVerificationError('JWKS_EMPTY', `No keys returned for ${provider}`, 502);
  }
  jwksCache.set(provider, { keys, fetchedAt: Date.now() });
  return keys;
}

async function findJwkForKid(provider: OAuthProvider, kid: string): Promise<JwkEntry> {
  const keys = await fetchJwks(provider, false);
  const match = keys.find((k) => k.kid === kid && k.kty === 'RSA');
  if (match) return match;

  const refreshed = await fetchJwks(provider, true);
  const retryMatch = refreshed.find((k) => k.kid === kid && k.kty === 'RSA');
  if (!retryMatch) {
    throw new OidcVerificationError('INVALID_TOKEN', 'Signing key not found for token', 401);
  }
  return retryMatch;
}

function parseClientIds(raw: string | undefined): string[] {
  if (!raw) return [];
  return raw
    .split(',')
    .map((item) => item.trim())
    .filter((item) => item.length > 0);
}

export function maskEmailHint(email: string | undefined): string | null {
  if (!email) return null;
  const trimmed = email.trim();
  const atIndex = trimmed.indexOf('@');
  if (atIndex <= 0 || atIndex === trimmed.length - 1) return null;
  const local = trimmed.slice(0, atIndex);
  const domain = trimmed.slice(atIndex + 1);
  return `${local[0]}***@${domain}`;
}

export async function verifyOidcIdToken(
  provider: OAuthProvider,
  idToken: string,
  env: Env,
): Promise<VerifiedOidcClaims> {
  const allowedAudiences = parseClientIds(
    provider === 'google' ? env.GOOGLE_CLIENT_IDS : env.APPLE_CLIENT_IDS,
  );
  if (allowedAudiences.length === 0) {
    throw new OidcVerificationError(
      'AUTH_NOT_CONFIGURED',
      `${provider} client IDs are not configured on the server`,
      503,
    );
  }

  const parts = idToken.split('.');
  if (parts.length !== 3) {
    throw new OidcVerificationError('INVALID_TOKEN', 'Malformed JWT structure', 401);
  }

  let header: JwtHeader;
  let payload: JwtPayload;
  try {
    header = parseJsonSegment<JwtHeader>(parts[0]);
    payload = parseJsonSegment<JwtPayload>(parts[1]);
  } catch {
    throw new OidcVerificationError('INVALID_TOKEN', 'Unreadable JWT payload', 401);
  }

  if (header.alg !== 'RS256' || typeof header.kid !== 'string' || !header.kid) {
    throw new OidcVerificationError('INVALID_TOKEN', 'Unsupported JWT algorithm or key id', 401);
  }

  const nowSec = Math.floor(Date.now() / 1000);
  if (typeof payload.exp !== 'number' || payload.exp <= nowSec - 60) {
    throw new OidcVerificationError('TOKEN_EXPIRED', 'ID token has expired', 401);
  }

  if (typeof payload.iss !== 'string' || !VALID_ISSUERS[provider].includes(payload.iss)) {
    throw new OidcVerificationError('INVALID_TOKEN', 'Invalid token issuer', 401);
  }

  const tokenAudiences = Array.isArray(payload.aud)
    ? payload.aud
    : typeof payload.aud === 'string'
      ? [payload.aud]
      : [];
  const hasAllowedAud = tokenAudiences.some((aud) => allowedAudiences.includes(aud));
  if (!hasAllowedAud) {
    throw new OidcVerificationError('INVALID_TOKEN', 'Token audience mismatch', 401);
  }

  if (typeof payload.sub !== 'string' || payload.sub.trim().length === 0) {
    throw new OidcVerificationError('INVALID_TOKEN', 'Missing subject claim', 401);
  }

  const jwk = await findJwkForKid(provider, header.kid);
  const cryptoKey = await crypto.subtle.importKey(
    'jwk',
    jwk,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['verify'],
  );

  const signedBytes = new TextEncoder().encode(`${parts[0]}.${parts[1]}`);
  const signatureBytes = decodeBase64Url(parts[2]);
  const valid = await crypto.subtle.verify(
    'RSASSA-PKCS1-v1_5',
    cryptoKey,
    signatureBytes,
    signedBytes,
  );
  if (!valid) {
    throw new OidcVerificationError('INVALID_TOKEN', 'Invalid JWT signature', 401);
  }

  return {
    provider,
    sub: payload.sub.trim(),
    emailHint: maskEmailHint(payload.email),
  };
}
