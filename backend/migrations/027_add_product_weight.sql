-- Optional product weight so carrier rate calculation can use real mass.
-- Unit is gram to avoid floating-point kilogram math.

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'products' AND column_name = 'berat_gram') THEN
    ALTER TABLE products ADD COLUMN berat_gram INTEGER CHECK (berat_gram >= 0);
  END IF;
END $$;

COMMENT ON COLUMN products.berat_gram IS 'Berat produk satuan dalam gram; null artinya belum diisi.';
