-- 038_add_product_photos
-- Foto tambahan produk. Total maksimal 3: foto_produk (utama) + foto_tambahan.

ALTER TABLE products
  ADD COLUMN IF NOT EXISTS foto_tambahan JSONB NOT NULL DEFAULT '[]'::jsonb;
