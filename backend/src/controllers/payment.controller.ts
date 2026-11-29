import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import { Request, Response } from 'express';
import { createPaymentSchema, paymentIdSchema } from '../validations/payment.validations';
import { createMidtransTransaction, verifyMidtransNotification } from '../services/midtrans.service';
import { notify } from '../services/notification.service';

// POST /api/payments — buat token pembayaran untuk pesanan
export const createPayment = async (req: AuthRequest, res: Response) => {
    const parsed = createPaymentSchema.safeParse(req.body);
    if (!parsed.success) {
        res.status(400).json({ error: 'Input tidak valid' });
        return;
    }

    const { order_id } = parsed.data;

    try {
        const orderResult = await pool.query('SELECT * FROM orders WHERE id = $1', [order_id]);
        if (orderResult.rows.length === 0) {
            res.status(404).json({ error: 'Pesanan tidak ditemukan' });
            return;
        }

        const order = orderResult.rows[0];
        if (Number(order.buyer_id) !== Number(req.user!.id)) {
            res.status(403).json({ error: 'Akses ditolak' });
            return;
        }
        if (order.status === 'cancelled') {
            res.status(400).json({ error: 'Pesanan sudah dibatalkan' });
            return;
        }

        // Buat transaksi Midtrans baru (termasuk retry pending)
        const midtrans = await createMidtransTransaction({
            order_id,
            gross_amount: Number(order.total_harga),
            customer_email: req.user!.email,
        });

        if (!midtrans) {
            res.status(500).json({ error: 'Gagal membuat transaksi Midtrans' });
            return;
        }

        const pending = await pool.query(
            'SELECT * FROM payments WHERE order_id = $1 AND status = $2 ORDER BY id DESC LIMIT 1',
            [order_id, 'pending']
        );

        let paymentRow;
        if (pending.rows.length > 0) {
            const upd = await pool.query(
                `UPDATE payments SET transaction_id = $1, jumlah_pembayaran = $2, updated_at = NOW() WHERE id = $3 RETURNING *`,
                [midtrans.midtransOrderId, order.total_harga, pending.rows[0].id]
            );
            paymentRow = upd.rows[0];
        } else {
            const ins = await pool.query(
                `INSERT INTO payments (order_id, jumlah_pembayaran, status, transaction_id)
                 VALUES ($1, $2, $3, $4)
                 RETURNING *`,
                [order_id, order.total_harga, 'pending', midtrans.midtransOrderId]
            );
            paymentRow = ins.rows[0];
        }

        res.status(201).json({
            message: 'Pembayaran berhasil dibuat',
            payment: paymentRow,
            snap_token: midtrans.token,
            redirect_url: midtrans.redirectUrl,
        });
    } catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Terjadi kesalahan pada server' });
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
        const orderResult = await pool.query('SELECT buyer_id, farmer_id FROM orders WHERE id = $1', [payment.order_id]);

        if (orderResult.rows.length === 0) {
            res.status(404).json({ error: 'Pesanan tidak ditemukan' });
            return;
        }

        const order = orderResult.rows[0];
        if (Number(order.buyer_id) !== Number(req.user!.id) && Number(order.farmer_id) !== Number(req.user!.id)) {
            res.status(403).json({ error: 'Akses ditolak' });
            return;
        }

        res.status(200).json({ payment: payment });
    } catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Terjadi kesalahan pada server' });
    }
};

// POST /api/payments/webhook — terima notifikasi dari Midtrans
export const handleMidtransWebhook = async (req: Request, res: Response) => {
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

        const transactionStatus = notification.transaction_status;
        // notification.order_id berbentuk `ORDER-{dbOrderId}-{ts}`
        const orderIdMatch = typeof notification.order_id === 'string'
            ? notification.order_id.match(/ORDER-(\d+)-/)
            : null;
        const dbOrderId = orderIdMatch ? Number(orderIdMatch[1]) : null;

        const paymentResult = dbOrderId
            ? await pool.query(
                'SELECT * FROM payments WHERE order_id = $1 ORDER BY id DESC LIMIT 1',
                [dbOrderId]
              )
            : await pool.query(
                'SELECT * FROM payments WHERE transaction_id = $1',
                [notification.transaction_id]
              );

        if (paymentResult.rows.length === 0) {
            res.status(404).json({ error: 'Pembayaran tidak ditemukan' });
            return;
        }

        const payment = paymentResult.rows[0];
        let newStatus = 'pending';

        if (transactionStatus === 'capture' || transactionStatus === 'settlement') {
            newStatus = 'paid';
        } else if (transactionStatus === 'pending') {
            newStatus = 'pending';
        } else if (transactionStatus === 'deny' || transactionStatus === 'cancel' || transactionStatus === 'expire') {
            newStatus = 'failed';
        } else if (transactionStatus === 'refund') {
            newStatus = 'refunded';
        }

        // Update status payment + catat Midtrans transaction_id asli
        await pool.query(
            'UPDATE payments SET status = $1, transaction_id = $2, updated_at = NOW() WHERE id = $3',
            [newStatus, notification.transaction_id || payment.transaction_id, payment.id]
        );

        // Jika lunas, update status order jadi confirmed
        if (newStatus === 'paid') {
            await pool.query(
                "UPDATE orders SET status = 'confirmed', updated_at = NOW() WHERE id = $1",
                [payment.order_id]
            );
            const orderInfo = await pool.query('SELECT buyer_id FROM orders WHERE id = $1', [payment.order_id]);
            if (orderInfo.rows.length) {
                await notify(orderInfo.rows[0].buyer_id, 'payment', 'Pembayaran berhasil',
                    `Pembayaran pesanan #${payment.order_id} berhasil.`,
                    { order_id: Number(payment.order_id), payment_id: Number(payment.id) });
            }
        }

        res.status(200).json({ message: 'Notifikasi berhasil diproses' });
    } catch (error) {
        console.error(error);
        res.status(500).json({ error: 'Terjadi kesalahan pada server' });
    }
};
