INSERT INTO categories (nama_kategori, deskripsi)
VALUES ('Umbi-umbian', 'Kentang, ubi, singkong, talas, dan sejenisnya')
ON CONFLICT (nama_kategori) DO NOTHING;