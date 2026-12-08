import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import { Response } from 'express';
import { paymentIdSchema } from '../validations/payment.validations';

// Pembuatan pembayaran via Midtrans sudah dihapus. Yang tersisa hanya
// pembacaan riwayat pembayaran lama agar data historis tetap bisa ditampilkan.

async function findOrderPayment(orderId: number) {
  const result = await pool.query(
    `SELECT * FROM payments WHERE order_id = $1 ORDER BY id DESC LIMIT 1`,
    [orderId]
  );
  return result.rows[0] ?? null;
}

function orderOwnerAllowed(order: any, userId: number): boolean {
  return Number(order.buyer_id) === Number(userId) || Number(order.farmer_id) === Number(userId);
}

// GET /api/payments/:id — detail pembayaran historis
export const getPaymentById = async (req: AuthRequest, res: Response) => {
  const parsed = paymentIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  try {
    const paymentResult = await pool.query('SELECT * FROM payments WHERE id = $1', [parsed.data.id]);
    if (paymentResult.rows.length === 0) {
      res.status(404).json({ error: 'Pembayaran tidak ditemukan' });
      return;
    }

    const payment = paymentResult.rows[0];
    const orderResult = await pool.query(
      'SELECT id, buyer_id, farmer_id, status, total_harga FROM orders WHERE id = $1',
      [payment.order_id]
    );
    if (orderResult.rows.length === 0) {
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }

    const order = orderResult.rows[0];
    if (!orderOwnerAllowed(order, Number(req.user!.id))) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }

    res.status(200).json({ payment, order_status: order.status });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

// GET /api/payments/order/:orderId — status pembayaran terbaru untuk order
export const getPaymentByOrder = async (req: AuthRequest, res: Response) => {
  const orderId = Number(req.params.orderId);
  if (!Number.isInteger(orderId) || orderId <= 0) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  try {
    const orderResult = await pool.query(
      'SELECT id, buyer_id, farmer_id, status, total_harga FROM orders WHERE id = $1',
      [orderId]
    );
    if (orderResult.rows.length === 0) {
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }
    const order = orderResult.rows[0];
    if (!orderOwnerAllowed(order, Number(req.user!.id))) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }

    const payment = await findOrderPayment(orderId);
    res.status(200).json({ payment, order_status: order.status });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};
