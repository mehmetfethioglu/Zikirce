CREATE TABLE IF NOT EXISTS player_sessions (
  token_hash TEXT PRIMARY KEY,
  player_id TEXT NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_player_sessions_player_id
  ON player_sessions (player_id, created_at DESC);

CREATE TABLE IF NOT EXISTS player_auth_links (
  provider TEXT NOT NULL,
  provider_sub TEXT NOT NULL,
  player_id TEXT NOT NULL,
  email_hint TEXT,
  linked_at INTEGER NOT NULL,
  PRIMARY KEY (provider, provider_sub)
);

CREATE INDEX IF NOT EXISTS idx_auth_links_player_id
  ON player_auth_links (player_id);

CREATE TABLE IF NOT EXISTS player_recovery_codes (
  code_hash TEXT PRIMARY KEY,
  player_id TEXT NOT NULL UNIQUE,
  created_at INTEGER NOT NULL
);
