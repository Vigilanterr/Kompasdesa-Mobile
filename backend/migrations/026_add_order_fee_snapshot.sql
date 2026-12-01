-- Add service-fee and shipping snapshots to orders so the transaction
-- remains readable after rate/shipping logic changes.

ALTER TABLE orders
  ADD COLUMN IF NOT EXISTS subtotal_produk NUMERIC(12,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS service_fee_rate   NUMERIC(5,4) NOT NULL DEFAULT 0.0050,
  ADD COLUMN IF NOT EXISTS service_fee_amount NUMERIC(12,2) NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS shipping_cost      NUMERIC(12,2) NOT NULL DEFAULT 0;

-- Backfill pesanan lama: asumsikan belum ada fee/ongkir terpisah.
UPDATE orders
SET subtotal_produk = total_harga
WHERE subtotal_produk = 0 AND total_harga > 0;

COMMENT ON COLUMN orders.subtotal_produk IS 'Subtotal produk sebelum fee dan ongkir';
COMMENT ON COLUMN orders.service_fee_rate   IS 'Tarif fee KompasDesa yang dipakai transaksi ini (snapshot)';
COMMENT ON COLUMN orders.service_fee_amount IS 'Jumlah fee yang dibebankan pada pembeli';
COMMENT ON COLUMN orders.shipping_cost      IS 'Biaya pengiriman aktual';
