import pool from '../config/db';
import { Response } from 'express';
import { AuthRequest } from '../middleware/auth.middleware';
import { notify } from '../services/notification.service';

const parseFotoUrls = (raw: unknown): string[] => {
  let value: unknown = raw;
  if (typeof raw === 'string') {
    try {
      value = JSON.parse(raw);
    } catch {
      return [];
    }
  }
  if (!Array.isArray(value)) return [];
  return value
    .filter((url): url is string => typeof url === 'string' && url.startsWith('http'))
    .slice(0, 5);
};

export const createReview = async (req: AuthRequest, res: Response) => {
  const buyerId = req.user!.id;
  const { order_id, rating, komentar, foto_urls } = req.body as any;
  const orderId = Number(order_id);
  const nilai = Number(rating);
  const fotoUrls = parseFotoUrls(foto_urls);

  if (!Number.isInteger(orderId) || !Number.isInteger(nilai) || nilai < 1 || nilai > 5) {
    res.status(400).json({ error: 'Rating harus antara 1 sampai 5' });
    return;
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const order = await client.query('SELECT * FROM orders WHERE id = $1 FOR UPDATE', [orderId]);
    if (order.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }
    if (Number(order.rows[0].buyer_id) !== buyerId) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Hanya pembeli pesanan ini yang dapat mengulas' });
      return;
    }
    if (order.rows[0].status !== 'completed') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Pesanan belum selesai' });
      return;
    }
    const duplicate = await client.query('SELECT 1 FROM reviews WHERE order_id = $1', [orderId]);
    if (duplicate.rows.length > 0) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Pesanan ini sudah diulas' });
      return;
    }

    const items = await client.query('SELECT product_id FROM order_items WHERE order_id = $1 ORDER BY id LIMIT 1', [orderId]);
    if (items.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Pesanan tidak memiliki produk' });
      return;
    }
    const productId = Number(items.rows[0].product_id);
    const farmerId = Number(order.rows[0].farmer_id);

    const review = await client.query(
      `INSERT INTO reviews (order_id, buyer_id, farmer_id, product_id, rating, komentar, foto_urls)
       VALUES ($1, $2, $3, $4, $5, $6, $7::jsonb) RETURNING *`,
      [orderId, buyerId, farmerId, productId, nilai, komentar ?? null, JSON.stringify(fotoUrls)],
    );

    await client.query(
      `UPDATE products
       SET rating = COALESCE((SELECT ROUND(AVG(rating)::numeric, 2) FROM reviews WHERE product_id = $1), 0),
           review_count = (SELECT COUNT(*)::int FROM reviews WHERE product_id = $1)
       WHERE id = $1`,
      [productId],
    );

    await client.query('COMMIT');

    await notify(farmerId, 'review', 'Ulasan baru',
      `Produk Anda mendapat rating ${nilai} bintang.`, { order_id: orderId, product_id: productId });

    res.status(201).json({ message: 'Ulasan berhasil dibuat', review: review.rows[0] });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const getReviews = async (req: AuthRequest, res: Response) => {
  const farmerId = req.query.farmer_id ? Number(req.query.farmer_id) : null;
  const productId = req.query.product_id ? Number(req.query.product_id) : null;
  if (!farmerId && !productId) {
    res.status(400).json({ error: 'farmer_id atau product_id diperlukan' });
    return;
  }
  const where = farmerId ? 'r.farmer_id = $1' : 'r.product_id = $1';
  try {
    const [rows, summary] = await Promise.all([
      pool.query(
        `SELECT r.id, r.rating, r.komentar, r.foto_urls, r.created_at,
                b.nama AS buyer_nama, b.profile_image AS buyer_image, p.nama_produk
         FROM reviews r
         JOIN users b ON b.id = r.buyer_id
         JOIN products p ON p.id = r.product_id
         WHERE ${where}
         ORDER BY r.created_at DESC`,
        [farmerId ?? productId],
      ),
      pool.query(
        `SELECT COUNT(*)::int AS total_reviews,
                COALESCE(ROUND(AVG(rating)::numeric, 2), 0) AS average_rating
         FROM reviews WHERE ${farmerId ? 'farmer_id' : 'product_id'} = $1`,
        [farmerId ?? productId],
      ),
    ]);
    res.status(200).json({ reviews: rows.rows, summary: summary.rows[0] });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};
