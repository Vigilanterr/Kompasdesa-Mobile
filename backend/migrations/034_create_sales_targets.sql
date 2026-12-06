-- 034_create_sales_targets
-- Target penjualan petani per periode.

CREATE TABLE IF NOT EXISTS sales_targets (
  id BIGSERIAL PRIMARY KEY,
  farmer_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  periode VARCHAR(20) NOT NULL DEFAULT 'monthly'
    CHECK (periode IN ('monthly', 'quarterly', 'yearly')),
  target_amount NUMERIC(14,2) NOT NULL CHECK (target_amount > 0),
  start_date DATE NOT NULL,
  end_date DATE NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  CHECK (end_date >= start_date)
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_sales_targets_farmer_periode
  ON sales_targets (farmer_id, periode, start_date);
