CREATE TABLE IF NOT EXISTS accounts (
  token TEXT PRIMARY KEY, closed INTEGER NOT NULL DEFAULT 0, revision INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE IF NOT EXISTS receipts (
  id TEXT PRIMARY KEY, token TEXT NOT NULL, product TEXT NOT NULL, quantity INTEGER NOT NULL,
  active INTEGER NOT NULL, credits INTEGER NOT NULL, signed_ms INTEGER NOT NULL
);
CREATE INDEX IF NOT EXISTS receipts_owner ON receipts(token, product);
CREATE TABLE IF NOT EXISTS spends (
  token TEXT NOT NULL, operation TEXT NOT NULL, item TEXT NOT NULL, cost INTEGER NOT NULL,
  PRIMARY KEY(token, operation), UNIQUE(token, item)
);
CREATE TRIGGER IF NOT EXISTS receipt_insert AFTER INSERT ON receipts
BEGIN UPDATE accounts SET revision=revision+1 WHERE token=NEW.token; END;
CREATE TRIGGER IF NOT EXISTS receipt_update AFTER UPDATE ON receipts
BEGIN UPDATE accounts SET revision=revision+1 WHERE token=NEW.token; END;
CREATE TRIGGER IF NOT EXISTS spend_insert AFTER INSERT ON spends
BEGIN UPDATE accounts SET revision=revision+1 WHERE token=NEW.token; END;
CREATE TABLE IF NOT EXISTS store_readiness (
  credential TEXT PRIMARY KEY, expires_ms INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS verified_chains (
  digest TEXT PRIMARY KEY, public_spki TEXT NOT NULL, expires_ms INTEGER NOT NULL
);
CREATE TABLE IF NOT EXISTS apple_certificates (
  digest TEXT PRIMARY KEY, chain_json TEXT NOT NULL, valid_to INTEGER NOT NULL, checked_ms INTEGER NOT NULL
);
