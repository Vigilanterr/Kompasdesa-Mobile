-- 037_seed_buyer_categories
INSERT INTO categories (nama_kategori, deskripsi) VALUES
  ('Semua', 'Semua komoditas'),
  ('Sayuran', 'Sayuran segar dari petani'),
  ('Buah-buahan', 'Buah-buahan segar dari petani'),
  ('Umbi-umbian', 'Kentang, ubi, singkong, talas, dan sejenisnya'),
  ('Rempah-rempah', 'Rempah dan bumbu dapur'),
  ('Biji-bijian', 'Biji-bijian dari petani'),
  ('Beras dan Serealia', 'Beras dan serealia'),
  ('Kacang-kacangan', 'Kacang-kacangan'),
  ('Hasil Perkebunan', 'Hasil perkebunan seperti kopi, kakao, kelapa, dll.'),
  ('Hasil Peternakan', 'Hasil peternakan seperti susu, telur, daging'),
  ('Hasil Perikanan', 'Hasil perikanan seperti ikan dan udang'),
  ('Hasil Olahan Pangan', 'Hasil olahan pangan'),
  ('Tanaman Pangan', 'Tanaman pangan seperti jagung, sorgum, dll.'),
  ('Bumbu Dapur', 'Bumbu dapur lengkap'),
  ('Lainnya', 'Komoditas lainnya')
ON CONFLICT (nama_kategori) DO NOTHING;
