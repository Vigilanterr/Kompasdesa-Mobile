-- 036_alter_orders_status_and_alamat.sql
-- Sederhana checkout KompasDesa: nonaktifkan pembayaran online (Midtrans)
-- dan hilangkan kewajiban alamat pembuat pesanan.

-- 1. Pesanan baru langsung diproses (status 'processing') tanpa harus melalui pembayaran.
ALTER TABLE orders ALTER COLUMN status SET DEFAULT 'processing';

-- 2. Alamat pengiriman tidak lagi wajib saat membuat pesanan (data lama aman).
ALTER TABLE orders ALTER COLUMN alamat_pengiriman DROP NOT NULL;

COMMENT ON COLUMN orders.status IS 'Status pesanan operasional. Pesanan baru dibuat dengan status "processing".';
