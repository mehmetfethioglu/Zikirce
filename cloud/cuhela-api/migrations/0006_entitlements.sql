CREATE TABLE IF NOT EXISTS player_entitlements (
  player_id TEXT PRIMARY KEY,
  plan_id TEXT NOT NULL,
  platform TEXT NOT NULL,
  purchase_token_hash TEXT NOT NULL,
  is_active INTEGER NOT NULL DEFAULT 1,
  expires_at INTEGER,
  verified_source TEXT NOT NULL DEFAULT 'store_receipt_pending',
  updated_at INTEGER NOT NULL
);
