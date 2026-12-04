CREATE TABLE IF NOT EXISTS weekly_league_tiers (
  player_id TEXT PRIMARY KEY,
  current_tier INTEGER NOT NULL DEFAULT 0,
  last_settled_week TEXT,
  last_outcome TEXT,
  last_rank INTEGER,
  updated_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS study_groups (
  group_code TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  owner_player_id TEXT NOT NULL,
  created_at INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS study_group_members (
  group_code TEXT NOT NULL,
  player_id TEXT NOT NULL,
  nickname TEXT NOT NULL,
  joined_at INTEGER NOT NULL,
  PRIMARY KEY (group_code, player_id)
);

CREATE INDEX IF NOT EXISTS idx_study_group_members_player
  ON study_group_members (player_id);
