-- Shared household pantry & live shopping list tables (Faz 2)

CREATE TABLE IF NOT EXISTS households (
  id TEXT PRIMARY KEY,
  invite_code TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  owner_user_id TEXT NOT NULL,
  revision INTEGER NOT NULL DEFAULT 1,
  snapshot_json TEXT NOT NULL DEFAULT '{"pantry":[],"shopping":[],"deletedPantryTags":[],"deletedShoppingTags":[]}',
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_households_invite_code ON households(invite_code);

CREATE TABLE IF NOT EXISTS household_members (
  household_id TEXT NOT NULL,
  app_user_id TEXT NOT NULL,
  display_name TEXT NOT NULL DEFAULT 'Ev Üyesi',
  role TEXT NOT NULL DEFAULT 'member',
  joined_at INTEGER NOT NULL,
  PRIMARY KEY (household_id, app_user_id)
);

CREATE INDEX IF NOT EXISTS idx_household_members_user ON household_members(app_user_id);
