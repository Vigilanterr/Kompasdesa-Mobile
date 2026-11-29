-- 017_alter_cart_items_negotiation
-- Snapshot harga kesepakatan di keranjang. Item negosiasi dan item biasa
-- untuk produk yang sama menjadi baris terpisah.
ALTER TABLE cart_items ADD COLUMN IF NOT EXISTS harga_satuan NUMERIC(12,2);
ALTER TABLE cart_items ADD COLUMN IF NOT EXISTS negotiation_id BIGINT;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'cart_items_negotiation_id_fkey') THEN
    ALTER TABLE cart_items ADD CONSTRAINT cart_items_negotiation_id_fkey
      FOREIGN KEY (negotiation_id) REFERENCES negotiations(id) ON DELETE SET NULL;
  END IF;
END $$;

-- Data lama tetap utuh: constraint unik lama diganti dua index parsial.
ALTER TABLE cart_items DROP CONSTRAINT IF EXISTS cart_items_cart_id_product_id_key;
CREATE UNIQUE INDEX IF NOT EXISTS uq_cart_items_regular
  ON cart_items (cart_id, product_id) WHERE negotiation_id IS NULL;
CREATE UNIQUE INDEX IF NOT EXISTS uq_cart_items_negotiation
  ON cart_items (cart_id, negotiation_id) WHERE negotiation_id IS NOT NULL;
