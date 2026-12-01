-- Pickup address snapshot per farmer. Keeps detailed address, receiver name,
-- phone, coordinates and postal code for self-pickup instructions without
-- altering the generic users.alamat text column already used by clients.

CREATE TABLE IF NOT EXISTS farmer_pickup_addresses (
  id            BIGSERIAL PRIMARY KEY,
  farmer_id     BIGINT NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  nama_toko     VARCHAR(150),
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
  rajaongkir_origin_id INTEGER,
  is_primary     BOOLEAN NOT NULL DEFAULT FALSE,
  created_at     TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at     TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_farmer_primary_pickup
  ON farmer_pickup_addresses (farmer_id) WHERE is_primary IS TRUE;

COMMENT ON TABLE farmer_pickup_addresses IS
  'Alamat pengambilan toko petani; mendukung self-pickup dan penunjuk lokasi ekspedisi.';
