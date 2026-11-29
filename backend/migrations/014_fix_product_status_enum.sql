-- 014_fix_product_status_enum
-- Align products.status enum with backend validation: ('ready','sold_out')

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'product_status_new') THEN
    CREATE TYPE product_status_new AS ENUM ('ready', 'sold_out');
  END IF;
END $$;

ALTER TABLE products
  ALTER COLUMN status DROP DEFAULT;

ALTER TABLE products
  ALTER COLUMN status TYPE product_status_new
  USING (
    CASE
      WHEN status::text IN ('ready', 'active') THEN 'ready'
      WHEN status::text IN ('sold_out', 'out_of_stock', 'inactive', 'draft') THEN 'sold_out'
      ELSE 'ready'
    END
  )::product_status_new;

ALTER TABLE products
  ALTER COLUMN status SET DEFAULT 'ready';

DROP TYPE IF EXISTS product_status;
ALTER TYPE product_status_new RENAME TO product_status;
