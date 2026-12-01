import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import { Request, Response } from 'express';
import { createPaymentSchema, paymentIdSchema } from '../validations/payment.validations';
import { createMidtransTransaction, verifyMidtransNotification } from '../services/midtrans.service';
import { notify } from '../services/notification.service';

type PaymentStatus = 'pending' | 'paid' | 'failed' | 'expired' | 'refunded';

const STATUS_RANK: Record<PaymentStatus, number> = {
  pending: 0,
  failed: 1,
  expired: 1,
  paid: 2,
  refunded: 3,
};

function mapMidtransStatus(transactionStatus: string, fraudStatus?: string): PaymentStatus {
  if (transactionStatus === 'capture') {
    return fraudStatus === 'accept' ? 'paid' : 'pending';
  }
  if (transactionStatus === 'settlement') return 'paid';
  if (transactionStatus === 'pending') return 'pending';
  if (transactionStatus === 'expire') return 'expired';
  if (transactionStatus === 'deny' || transactionStatus === 'cancel') return 'failed';
  if (transactionStatus === 'refund' || transactionStatus === 'partial_refund' || transactionStatus === 'chargeback') {
    return 'refunded';
  }
  return 'pending';
}

function canTransition(from: PaymentStatus, to: PaymentStatus): boolean {
  if (from === to) return true;
  if (from === 'paid') return to === 'refunded';
  if (from === 'refunded') return false;
  return STATUS_RANK[to] >= STATUS_RANK[from];
}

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

// POST /api/payments — buat atau ambil token pembayaran untuk pesanan
export const createPayment = async (req: AuthRequest, res: Response) => {
  const parsed = createPaymentSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  const { order_id } = parsed.data;
  const userId = Number(req.user!.id);

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    const orderResult = await client.query(
      `SELECT * FROM orders WHERE id = $1 FOR UPDATE`,
      [order_id]
    );
    if (orderResult.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }

    const order = orderResult.rows[0];
    if (Number(order.buyer_id) !== userId) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }
    if (order.status === 'cancelled') {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Pesanan sudah dibatalkan' });
      return;
    }

    const existing = await client.query(
      `SELECT * FROM payments WHERE order_id = $1 ORDER BY id DESC LIMIT 1 FOR UPDATE`,
      [order_id]
    );
    const payment = existing.rows[0] ?? null;

    if (payment?.status === 'paid') {
      await client.query('COMMIT');
      res.status(200).json({
        message: 'Pesanan sudah dibayar',
        payment,
        snap_token: null,
        redirect_url: null,
      });
      return;
    }

    const grossAmount = Math.round(Number(order.total_harga));
    if (!Number.isFinite(grossAmount) || grossAmount <= 0) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Nominal pesanan tidak valid' });
      return;
    }

    const midtrans = await createMidtransTransaction({
      order_id,
      gross_amount: grossAmount,
      customer_email: req.user!.email,
    });

    if (!midtrans) {
      await client.query('ROLLBACK');
      res.status(502).json({ error: 'Gagal membuat transaksi Midtrans' });
      return;
    }

    let paymentRow;
    if (payment && (payment.status === 'pending' || payment.status === 'failed' || payment.status === 'expired')) {
      const upd = await client.query(
        `UPDATE payments
         SET transaction_id = $1,
             midtrans_order_id = $1,
             gross_amount = $2,
             jumlah_pembayaran = $2,
             status = 'pending',
             tanggal_pembayaran = NULL,
             updated_at = NOW()
         WHERE id = $3
         RETURNING *`,
        [midtrans.midtransOrderId, grossAmount, payment.id]
      );
      paymentRow = upd.rows[0];
    } else {
      const ins = await client.query(
        `INSERT INTO payments (
           order_id, jumlah_pembayaran, status, transaction_id, midtrans_order_id, gross_amount
         ) VALUES ($1, $2, 'pending', $3, $3, $2)
         RETURNING *`,
        [order_id, grossAmount, midtrans.midtransOrderId]
      );
      paymentRow = ins.rows[0];
    }

    await client.query('COMMIT');

    res.status(201).json({
      message: 'Pembayaran berhasil dibuat',
      payment: paymentRow,
      snap_token: midtrans.token,
      redirect_url: midtrans.redirectUrl,
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

// GET /api/payments/:id — detail pembayaran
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

// POST /api/payments/webhook — terima notifikasi dari Midtrans
export const handleMidtransWebhook = async (req: Request, res: Response) => {
  const client = await pool.connect();
  try {
    const notification = req.body as any;
    if (!notification || typeof notification !== 'object') {
      res.status(400).json({ error: 'Bad request' });
      return;
    }

    const verified = verifyMidtransNotification(notification);
    if (!verified) {
      res.status(401).json({ error: 'Notifikasi tidak valid' });
      return;
    }

    const transactionStatus = String(notification.transaction_status || '');
    const fraudStatus = String(notification.fraud_status || '');
    const nextStatus = mapMidtransStatus(transactionStatus, fraudStatus);
    const midtransOrderId = String(notification.order_id || '');
    const midtransTxId = String(notification.transaction_id || '');
    const grossAmount = Math.round(Number(notification.gross_amount || 0));

    const orderIdMatch = midtransOrderId.match(/^ORDER-(\d+)-/);
    const dbOrderId = orderIdMatch ? Number(orderIdMatch[1]) : null;
    if (!dbOrderId) {
      res.status(400).json({ error: 'order_id tidak valid' });
      return;
    }

    await client.query('BEGIN');

    const orderResult = await client.query(
      'SELECT id, buyer_id, status, total_harga FROM orders WHERE id = $1 FOR UPDATE',
      [dbOrderId]
    );
    if (orderResult.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }
    const order = orderResult.rows[0];
    const expectedAmount = Math.round(Number(order.total_harga));
    if (Number.isFinite(grossAmount) && grossAmount > 0 && grossAmount !== expectedAmount) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Nominal tidak sesuai' });
      return;
    }

    const paymentResult = await client.query(
      `SELECT * FROM payments
       WHERE order_id = $1
          OR midtrans_order_id = $2
          OR (transaction_id = $3 AND transaction_id IS NOT NULL)
       ORDER BY id DESC LIMIT 1 FOR UPDATE`,
      [dbOrderId, midtransOrderId, midtransTxId]
    );
    if (paymentResult.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Pembayaran tidak ditemukan' });
      return;
    }

    const payment = paymentResult.rows[0];
    const currentStatus = String(payment.status) as PaymentStatus;
    if (!canTransition(currentStatus, nextStatus)) {
      await client.query('COMMIT');
      res.status(200).json({ message: 'Notifikasi diabaikan (transisi status tidak valid)' });
      return;
    }

    // Idempotent: jika status sama dan sudah punya tx id yang sama, cukup ACK.
    if (currentStatus === nextStatus && String(payment.transaction_id || '') === midtransTxId) {
      await client.query('COMMIT');
      res.status(200).json({ message: 'Notifikasi sudah diproses' });
      return;
    }

    const paidAt = nextStatus === 'paid' ? 'NOW()' : 'tanggal_pembayaran';
    await client.query(
      `UPDATE payments
       SET status = $1,
           transaction_id = COALESCE(NULLIF($2, ''), transaction_id),
           midtrans_order_id = COALESCE(NULLIF($3, ''), midtrans_order_id),
           gross_amount = COALESCE($4, gross_amount),
           tanggal_pembayaran = ${paidAt === 'NOW()' ? 'NOW()' : 'tanggal_pembayaran'},
           updated_at = NOW()
       WHERE id = $5`,
      [nextStatus, midtransTxId, midtransOrderId, Number.isFinite(grossAmount) && grossAmount > 0 ? grossAmount : null, payment.id]
    );

    if (nextStatus === 'paid' && order.status !== 'cancelled' && order.status !== 'completed') {
      await client.query(
        `UPDATE orders SET status = 'confirmed', updated_at = NOW() WHERE id = $1 AND status IN ('pending', 'confirmed')`,
        [dbOrderId]
      );
    }

    await client.query('COMMIT');

    if (nextStatus === 'paid' && currentStatus !== 'paid') {
      await notify(order.buyer_id, 'payment', 'Pembayaran berhasil',
        `Pembayaran pesanan #${dbOrderId} berhasil.`,
        { order_id: dbOrderId, payment_id: Number(payment.id) });
    }

    res.status(200).json({ message: 'Notifikasi berhasil diproses' });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};
