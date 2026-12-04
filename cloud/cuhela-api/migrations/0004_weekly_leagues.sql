CREATE TABLE IF NOT EXISTS weekly_league_members (
  week_key TEXT NOT NULL,
  tier INTEGER NOT NULL DEFAULT 0,
  cohort_id INTEGER NOT NULL DEFAULT 1,
  player_id TEXT NOT NULL,
  nickname TEXT NOT NULL,
  weekly_score INTEGER NOT NULL DEFAULT 0,
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (week_key, player_id)
);

CREATE INDEX IF NOT EXISTS idx_weekly_cohort
  ON weekly_league_members (week_key, tier, cohort_id, weekly_score DESC, updated_at ASC);
