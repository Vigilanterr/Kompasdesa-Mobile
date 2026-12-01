-- Store the exact Midtrans order reference and gross amount alongside the DB
-- order_id so webhook reconciliation and retry logic stay deterministic even
-- when the underlying order total is later audited or adjusted.

ALTER TABLE payments
  ADD COLUMN IF NOT EXISTS midtrans_order_id VARCHAR(150) UNIQUE,
  ADD COLUMN IF NOT EXISTS gross_amount       NUMERIC(12,2);

CREATE INDEX IF NOT EXISTS idx_payments_midtrans_order
  ON payments (midtrans_order_id);

COMMENT ON COLUMN payments.midtrans_order_id IS
  'OrderId unik dari Midtrans (ORDER-{dbOrderId}-{ts}).';
COMMENT ON COLUMN payments.gross_amount IS
  'Total nominal rupiah yang dikirim ke Midtrans untuk transaksi ini.';
