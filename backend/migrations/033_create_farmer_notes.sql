-- 033_create_farmer_notes
-- Catatan panen / jurnal petani (terpisah dari jadwal panen).

CREATE TABLE IF NOT EXISTS farmer_notes (
  id BIGSERIAL PRIMARY KEY,
  farmer_id BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  product_id BIGINT REFERENCES products(id) ON DELETE SET NULL,
  judul VARCHAR(150) NOT NULL,
  catatan TEXT NOT NULL,
  tipe VARCHAR(20) NOT NULL DEFAULT 'catatan'
    CHECK (tipe IN ('catatan', 'panen', 'penjualan', 'biaya')),
  tanggal DATE NOT NULL DEFAULT CURRENT_DATE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_farmer_notes_farmer_tanggal
  ON farmer_notes (farmer_id, tanggal DESC);
CREATE INDEX IF NOT EXISTS idx_farmer_notes_product
  ON farmer_notes (product_id);
