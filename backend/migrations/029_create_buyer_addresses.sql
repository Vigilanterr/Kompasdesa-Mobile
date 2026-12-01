-- Saved buyer delivery addresses. Keeps historical checkout addresses separate
-- from the lightweight users.alamat profile field, and lets buyers reuse saves.

CREATE TABLE IF NOT EXISTS buyer_addresses (
  id            BIGSERIAL PRIMARY KEY,
  buyer_id      BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  nama_penerima VARCHAR(150),
  no_hp         VARCHAR(30),
  provinsi      VARCHAR(100),
  kota          VARCHAR(100),
  kecamatan     VARCHAR(100),
  kelurahan     VARCHAR(100),
  kode_pos      VARCHAR(10),
  alamat_lengkap TEXT,
  detail_lokasi  TEXT,
  latitude       NUMERIC(10,7),
  longitude      NUMERIC(10,7),
  rajaongkir_destination_id INTEGER,
  label         VARCHAR(50),
  is_default    BOOLEAN NOT NULL DEFAULT FALSE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_buyer_default_address
  ON buyer_addresses (buyer_id) WHERE is_default IS TRUE;

COMMENT ON TABLE buyer_addresses IS
  'Simpanan alamat penerima milik pembeli untuk mempercepat checkout berulang.';
