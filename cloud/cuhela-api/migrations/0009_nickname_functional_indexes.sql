CREATE INDEX IF NOT EXISTS idx_player_sync_nickname_norm
  ON player_sync (LOWER(TRIM(nickname)), player_id);

CREATE INDEX IF NOT EXISTS idx_daily_leaderboard_nickname_norm
  ON daily_leaderboard (LOWER(TRIM(nickname)), player_id);
