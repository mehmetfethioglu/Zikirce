CREATE INDEX IF NOT EXISTS idx_daily_leaderboard_player_updated
  ON daily_leaderboard (player_id, updated_at DESC, score);

CREATE INDEX IF NOT EXISTS idx_daily_leaderboard_date_score_updated
  ON daily_leaderboard (date_key, score DESC, updated_at ASC);

CREATE INDEX IF NOT EXISTS idx_weekly_league_members_player_week
  ON weekly_league_members (player_id, week_key DESC);
