CREATE TABLE IF NOT EXISTS player_push_tokens (
  player_id TEXT PRIMARY KEY,
  fcm_token TEXT NOT NULL,
  platform TEXT NOT NULL DEFAULT 'android',
  rank_alerts_enabled INTEGER NOT NULL DEFAULT 1,
  tz_offset_min INTEGER NOT NULL DEFAULT 180,
  last_overtake_push_at INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_push_tokens_enabled
  ON player_push_tokens (rank_alerts_enabled, updated_at);
