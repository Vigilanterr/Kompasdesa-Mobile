-- Snapshot the chosen delivery method and real courier quote on each order so
-- the transaction stays auditable after provider rates change.

ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS shipping_method       VARCHAR(20) NOT NULL DEFAULT 'pickup',
  ADD COLUMN IF NOT EXISTS shipping_courier      VARCHAR(20),
  ADD COLUMN IF NOT EXISTS shipping_service      VARCHAR(50),
  ADD COLUMN IF NOT EXISTS shipping_eta          VARCHAR(30),
  ADD COLUMN IF NOT EXISTS shipping_weight_gram  INTEGER,
  ADD COLUMN IF NOT EXISTS shipping_origin_city_id INTEGER,
  ADD COLUMN IF NOT EXISTS shipping_destination_city_id INTEGER;

COMMENT ON COLUMN orders.shipping_method IS 'pickup (ambil sendiri) atau expedition (kurir)';
COMMENT ON COLUMN orders.shipping_weight_gram IS 'Total berat produk pesanan dalam gram';
