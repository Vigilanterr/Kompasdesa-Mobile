DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'harvest_status') THEN
    CREATE TYPE harvest_status AS ENUM ('planned', 'harvested', 'cancelled');
  END IF;
END $$;

CREATE TABLE IF NOT EXISTS harvest_schedules (
  id BIGSERIAL PRIMARY KEY,
  farmer_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  product_id BIGINT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  tanggal DATE NOT NULL,
  estimasi_jumlah NUMERIC(12,3) NOT NULL CHECK (estimasi_jumlah > 0),
  status harvest_status NOT NULL DEFAULT 'planned',
  catatan TEXT,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_harvest_farmer_tanggal ON harvest_schedules (farmer_id, tanggal);
CREATE INDEX IF NOT EXISTS idx_harvest_product ON harvest_schedules (product_id);
