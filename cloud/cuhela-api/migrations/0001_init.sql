CREATE TABLE IF NOT EXISTS player_sync (
  player_id TEXT PRIMARY KEY,
  token_hash TEXT NOT NULL,
  nickname TEXT NOT NULL,
  progress_json TEXT NOT NULL,
  updated_at INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS daily_leaderboard (
  date_key TEXT NOT NULL,
  player_id TEXT NOT NULL,
  nickname TEXT NOT NULL,
  score INTEGER NOT NULL,
  elapsed_ms INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (date_key, player_id)
);

CREATE INDEX IF NOT EXISTS idx_daily_rank
  ON daily_leaderboard (date_key, score DESC, elapsed_ms ASC);
