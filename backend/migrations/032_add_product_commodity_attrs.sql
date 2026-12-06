-- 032_add_product_commodity_attrs
-- Atribut komoditas yang dipakai UI petani (harga nego, kualitas, publikasi).

ALTER TABLE products
  ADD COLUMN IF NOT EXISTS min_price NUMERIC(12,2),
  ADD COLUMN IF NOT EXISTS max_price NUMERIC(12,2),
  ADD COLUMN IF NOT EXISTS fixed_price NUMERIC(12,2),
  ADD COLUMN IF NOT EXISTS min_weight_for_nego NUMERIC(12,3),
  ADD COLUMN IF NOT EXISTS quality VARCHAR(30),
  ADD COLUMN IF NOT EXISTS is_published BOOLEAN NOT NULL DEFAULT TRUE,
  ADD COLUMN IF NOT EXISTS lokasi TEXT;

ALTER TABLE farmer_profiles
  ADD COLUMN IF NOT EXISTS nama_toko VARCHAR(150);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'products_price_range_check'
  ) THEN
    ALTER TABLE products ADD CONSTRAINT products_price_range_check
      CHECK (
        min_price IS NULL OR max_price IS NULL OR max_price >= min_price
      );
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_products_published
  ON products (is_published) WHERE is_published IS TRUE;
