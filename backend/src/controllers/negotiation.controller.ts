import { Response } from 'express';
import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import {
  negotiationIdSchema,
  createNegotiationSchema,
  counterNegotiationSchema,
} from '../validations/negotiation.validations';
import { getOrCreateRoom } from '../services/chat.service';
import { negotiationCard } from '../services/negotiation.service';
import { notify } from '../services/notification.service';

const rupiah = (n: number) => 'Rp' + Math.round(n).toString().replace(/\B(?=(\d{3})+(?!\d))/g, '.');

const detail = async (id: number, userId: number) => {
  const result = await pool.query(
    `SELECT n.*, p.nama_produk, p.satuan, b.nama AS buyer_nama, f.nama AS farmer_nama
     FROM negotiations n
     JOIN products p ON p.id = n.product_id
     JOIN users b ON b.id = n.buyer_id
     JOIN users f ON f.id = n.farmer_id
     WHERE n.id = $1 AND (n.buyer_id = $2 OR n.farmer_id = $2)`,
    [id, userId]
  );
  if (result.rows.length === 0) return null;

  const offers = await pool.query(
    'SELECT * FROM negotiation_offers WHERE negotiation_id = $1 ORDER BY id ASC',
    [id]
  );
  return {
    ...result.rows[0],
    id: Number(result.rows[0].id),
    buyer_id: Number(result.rows[0].buyer_id),
    farmer_id: Number(result.rows[0].farmer_id),
    product_id: Number(result.rows[0].product_id),
    room_id: Number(result.rows[0].room_id),
    current_offer_id: result.rows[0].current_offer_id ? Number(result.rows[0].current_offer_id) : null,
    accepted_offer_id: result.rows[0].accepted_offer_id ? Number(result.rows[0].accepted_offer_id) : null,
    offers: offers.rows.map((offer) => ({ ...offer, id: Number(offer.id), negotiation_id: Number(offer.negotiation_id), offered_by: Number(offer.offered_by) })),
    card: await negotiationCard(id),
  };
};

const logChat = async (
  client: any,
  roomId: number,
  senderId: number,
  message: string,
  messageType: string,
  negotiationId: number
) => {
  await client.query(
    `INSERT INTO chat_messages (room_id, sender_id, message, message_type, negotiation_id)
     VALUES ($1, $2, $3, $4, $5)`,
    [roomId, senderId, message, messageType, negotiationId]
  );
  await client.query('UPDATE chat_rooms SET last_message_at = NOW(), updated_at = NOW() WHERE id = $1', [roomId]);
};

export const createNegotiation = async (req: AuthRequest, res: Response) => {
  const parsed = createNegotiationSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  const buyerId = req.user!.id;
  const { product_id, price, quantity, message } = parsed.data;
  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    const product = await client.query('SELECT farmer_id, stok, status, satuan, nama_produk FROM products WHERE id = $1', [product_id]);
    if (product.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Produk tidak ditemukan' });
      return;
    }
    const p = product.rows[0];
    if (p.status !== 'ready') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Produk tidak tersedia' });
      return;
    }
    if (Number(p.stok) < quantity) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Jumlah melebihi stok produk' });
      return;
    }
    if (parsed.data.farmer_id && Number(parsed.data.farmer_id) !== Number(p.farmer_id)) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Produk tidak dimiliki oleh petani tersebut' });
      return;
    }

    const farmer = await client.query('SELECT role FROM users WHERE id = $1', [p.farmer_id]);
    if (farmer.rows.length === 0 || farmer.rows[0].role !== 'petani') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Penjual produk bukan petani' });
      return;
    }

    const farmerId = Number(p.farmer_id);
    const room = await getOrCreateRoom(client, buyerId, farmerId);
    const negotiation = await client.query(
      `INSERT INTO negotiations (buyer_id, farmer_id, product_id, room_id, status, initiated_by)
       VALUES ($1, $2, $3, $4, 'pending', $1) RETURNING *`,
      [buyerId, farmerId, product_id, room.id]
    );
    const offer = await client.query(
      `INSERT INTO negotiation_offers (negotiation_id, offered_by, price, quantity, message, status)
       VALUES ($1, $2, $3, $4, $5, 'pending') RETURNING *`,
      [negotiation.rows[0].id, buyerId, price, quantity, message ?? null]
    );
    await client.query('UPDATE negotiations SET current_offer_id = $1 WHERE id = $2', [offer.rows[0].id, negotiation.rows[0].id]);
    await logChat(
      client,
      room.id,
      buyerId,
      `Penawaran ${price} per ${p.satuan} untuk ${quantity} ${p.satuan}`,
      'negotiation',
      Number(negotiation.rows[0].id)
    );

    await client.query('COMMIT');
    await notify(farmerId, 'negotiation', 'Penawaran baru masuk',
      `Penawaran ${rupiah(price)} per ${p.satuan} untuk ${quantity} ${p.satuan}.`,
      { negotiation_id: Number(negotiation.rows[0].id), room_id: Number(room.id) });
    res.status(201).json({
      message: 'Negosiasi diajukan',
      negotiation: await detail(Number(negotiation.rows[0].id), buyerId),
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const getNegotiations = async (req: AuthRequest, res: Response) => {
  const userId = req.user!.id;
  try {
    const result = await pool.query(
      `SELECT n.*, p.nama_produk, p.satuan, o.price AS current_price, o.quantity AS current_quantity,
              o.status AS offer_status, o.offered_by AS current_offered_by,
              b.nama AS buyer_nama, f.nama AS farmer_nama
       FROM negotiations n
       JOIN products p ON p.id = n.product_id
       JOIN users b ON b.id = n.buyer_id
       JOIN users f ON f.id = n.farmer_id
       LEFT JOIN negotiation_offers o ON o.id = n.current_offer_id
       WHERE n.buyer_id = $1 OR n.farmer_id = $1
       ORDER BY n.updated_at DESC`,
      [userId]
    );
    const negotiations = await Promise.all(
      result.rows.map(async (row: any) => ({
        ...row,
        id: Number(row.id),
        buyer_id: Number(row.buyer_id),
        farmer_id: Number(row.farmer_id),
        product_id: Number(row.product_id),
        room_id: Number(row.room_id),
        card: await negotiationCard(Number(row.id)),
      }))
    );
    res.status(200).json({ negotiations });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getNegotiationById = async (req: AuthRequest, res: Response) => {
  const parsed = negotiationIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }
  try {
    const negotiation = await detail(parsed.data.id, req.user!.id);
    if (!negotiation) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }
    res.status(200).json({ negotiation });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const counterNegotiation = async (req: AuthRequest, res: Response) => {
  const idParsed = negotiationIdSchema.safeParse(req.params);
  const bodyParsed = counterNegotiationSchema.safeParse(req.body);
  if (!idParsed.success || !bodyParsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  const id = idParsed.data.id;
  const userId = req.user!.id;
  const { price, quantity, message } = bodyParsed.data;
  const client = await pool.connect();

  try {
    await client.query('BEGIN');
    const negotiation = await client.query(
      'SELECT * FROM negotiations WHERE id = $1 AND (buyer_id = $2 OR farmer_id = $2) FOR UPDATE',
      [id, userId]
    );
    if (negotiation.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }
    const n = negotiation.rows[0];
    if (n.status !== 'pending') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Negosiasi sudah selesai' });
      return;
    }
    const current = await client.query('SELECT * FROM negotiation_offers WHERE id = $1', [n.current_offer_id]);
    if (current.rows.length === 0 || Number(current.rows[0].offered_by) === Number(userId)) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Hanya pihak penerima yang dapat membalas penawaran' });
      return;
    }
    const product = await client.query('SELECT stok, status, satuan FROM products WHERE id = $1', [n.product_id]);
    if (product.rows[0]?.status !== 'ready' || Number(product.rows[0]?.stok) < quantity) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Produk tidak tersedia atau stok tidak mencukupi' });
      return;
    }

    await client.query("UPDATE negotiation_offers SET status = 'superseded' WHERE id = $1", [n.current_offer_id]);
    const offer = await client.query(
      `INSERT INTO negotiation_offers (negotiation_id, offered_by, price, quantity, message, status)
       VALUES ($1, $2, $3, $4, $5, 'pending') RETURNING *`,
      [id, userId, price, quantity, message ?? null]
    );
    await client.query('UPDATE negotiations SET current_offer_id = $1, updated_at = NOW() WHERE id = $2', [offer.rows[0].id, id]);
    await logChat(
      client,
      n.room_id,
      userId,
      `Penawaran balik ${price} per ${product.rows[0].satuan} untuk ${quantity} ${product.rows[0].satuan}`,
      'negotiation',
      id
    );

    await client.query('COMMIT');
    const counterTarget = Number(n.buyer_id) === Number(userId) ? Number(n.farmer_id) : Number(n.buyer_id);
    await notify(counterTarget, 'negotiation', 'Penawaran balik',
      `Penawaran balik ${rupiah(price)} per ${product.rows[0].satuan} untuk ${quantity} ${product.rows[0].satuan}.`,
      { negotiation_id: id, room_id: Number(n.room_id) });
    res.status(201).json({ message: 'Penawaran balik dikirim', negotiation: await detail(id, userId) });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

const resolveOffer = async (req: AuthRequest, res: Response, action: 'accept' | 'reject') => {
  const parsed = negotiationIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  const id = parsed.data.id;
  const userId = req.user!.id;
  const client = await pool.connect();

  try {
    await client.query('BEGIN');
    const negotiation = await client.query(
      'SELECT * FROM negotiations WHERE id = $1 AND (buyer_id = $2 OR farmer_id = $2) FOR UPDATE',
      [id, userId]
    );
    if (negotiation.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }
    const n = negotiation.rows[0];
    if (n.status !== 'pending') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Negosiasi sudah selesai' });
      return;
    }
    const offer = await client.query('SELECT * FROM negotiation_offers WHERE id = $1', [n.current_offer_id]);
    if (offer.rows.length === 0 || Number(offer.rows[0].offered_by) === Number(userId)) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Tidak dapat memproses penawaran sendiri' });
      return;
    }

    if (action === 'accept') {
      const product = await client.query('SELECT stok, satuan FROM products WHERE id = $1', [n.product_id]);
      if (!product.rows[0] || Number(product.rows[0].stok) < Number(offer.rows[0].quantity)) {
        await client.query('ROLLBACK');
        res.status(400).json({ error: 'Stok tidak mencukupi' });
        return;
      }
      await client.query("UPDATE negotiation_offers SET status = 'accepted' WHERE id = $1", [offer.rows[0].id]);
      await client.query(
        `UPDATE negotiations SET status = 'accepted', accepted_offer_id = $1, accepted_at = NOW(), updated_at = NOW() WHERE id = $2`,
        [offer.rows[0].id, id]
      );
      await logChat(client, n.room_id, userId, 'Penawaran disetujui', 'system', id);
    } else {
      await client.query("UPDATE negotiation_offers SET status = 'rejected' WHERE id = $1", [offer.rows[0].id]);
      await client.query("UPDATE negotiations SET status = 'rejected', updated_at = NOW() WHERE id = $1", [id]);
      await logChat(client, n.room_id, userId, 'Penawaran ditolak', 'system', id);
    }

    await client.query('COMMIT');
    const offerAuthor = Number(offer.rows[0].offered_by);
    await notify(offerAuthor, 'negotiation',
      action === 'accept' ? 'Penawaran diterima' : 'Penawaran ditolak',
      action === 'accept'
        ? 'Penawaran Anda disetujui. Lanjutkan ke pembayaran dari keranjang.'
        : 'Penawaran Anda ditolak.',
      { negotiation_id: id, room_id: Number(n.room_id) });
    res.status(200).json({
      message: action === 'accept' ? 'Penawaran disetujui' : 'Penawaran ditolak',
      negotiation: await detail(id, userId),
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const acceptNegotiation = (req: AuthRequest, res: Response) => resolveOffer(req, res, 'accept');
export const rejectNegotiation = (req: AuthRequest, res: Response) => resolveOffer(req, res, 'reject');

export const cancelNegotiation = async (req: AuthRequest, res: Response) => {
  const parsed = negotiationIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  const id = parsed.data.id;
  const userId = req.user!.id;
  const client = await pool.connect();

  try {
    await client.query('BEGIN');
    const negotiation = await client.query(
      'SELECT * FROM negotiations WHERE id = $1 AND buyer_id = $2 FOR UPDATE',
      [id, userId]
    );
    if (negotiation.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }
    const n = negotiation.rows[0];
    if (n.status !== 'pending') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Negosiasi sudah selesai' });
      return;
    }

    await client.query("UPDATE negotiation_offers SET status = 'superseded' WHERE id = $1 AND status = 'pending'", [n.current_offer_id]);
    await client.query("UPDATE negotiations SET status = 'cancelled', updated_at = NOW() WHERE id = $1", [id]);
    await logChat(client, n.room_id, userId, 'Negosiasi dibatalkan pembeli', 'system', id);

    await client.query('COMMIT');
    res.status(200).json({ message: 'Negosiasi dibatalkan', negotiation: await detail(id, userId) });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const addNegotiationToCart = async (req: AuthRequest, res: Response) => {
  const parsed = negotiationIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  const id = parsed.data.id;
  const buyerId = req.user!.id;
  const client = await pool.connect();

  try {
    await client.query('BEGIN');
    const negotiation = await client.query(
      'SELECT * FROM negotiations WHERE id = $1 AND buyer_id = $2 FOR UPDATE',
      [id, buyerId]
    );
    if (negotiation.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }
    const n = negotiation.rows[0];
    if (n.status !== 'accepted') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Hanya negosiasi yang disetujui yang dapat dimasukkan ke keranjang' });
      return;
    }
    if (n.added_to_cart_at) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Kesepakatan ini sudah dimasukkan ke keranjang' });
      return;
    }

    const offer = await client.query('SELECT * FROM negotiation_offers WHERE id = $1', [n.accepted_offer_id]);
    const product = await client.query('SELECT status, stok FROM products WHERE id = $1', [n.product_id]);
    if (!offer.rows[0] || !product.rows[0]) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Penawaran atau produk tidak ditemukan' });
      return;
    }
    if (product.rows[0].status !== 'ready' || Number(product.rows[0].stok) < Number(offer.rows[0].quantity)) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Produk tidak tersedia atau stok tidak mencukupi' });
      return;
    }

    let cart = await client.query('SELECT id FROM carts WHERE buyer_id = $1', [buyerId]);
    if (cart.rows.length === 0) {
      cart = await client.query('INSERT INTO carts (buyer_id) VALUES ($1) RETURNING id', [buyerId]);
    }
    const item = await client.query(
      `INSERT INTO cart_items (cart_id, product_id, jumlah, harga_satuan, negotiation_id)
       VALUES ($1, $2, $3, $4, $5) RETURNING *`,
      [cart.rows[0].id, n.product_id, offer.rows[0].quantity, offer.rows[0].price, id]
    );
    await client.query('UPDATE negotiations SET added_to_cart_at = NOW(), updated_at = NOW() WHERE id = $1', [id]);
    await logChat(client, n.room_id, buyerId, 'Kesepakatan dimasukkan ke keranjang', 'system', id);

    await client.query('COMMIT');
    res.status(201).json({
      message: 'Kesepakatan berhasil dimasukkan ke keranjang',
      cart_item: { ...item.rows[0], id: Number(item.rows[0].id) },
    });
  } catch (error: any) {
    await client.query('ROLLBACK');
    if (error?.code === '23505') {
      res.status(400).json({ error: 'Kesepakatan ini sudah ada di keranjang' });
      return;
    }
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};
