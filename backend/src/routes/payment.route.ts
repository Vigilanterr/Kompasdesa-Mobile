/**
 * Riwayat pembayaran (read-only). Pembuatan pembayaran & webhook Midtrans
 * sudah dihapus dari sistem.
 *
 * @openapi
 * /api/payments/{id}:
 *   get:
 *     tags: [Payments]
 *     summary: Detail pembayaran historis
 *     security: [{ bearerAuth: [] }]
 *     parameters:
 *       - in: path
 *         name: id
 *         required: true
 *         schema: { type: integer }
 *     responses:
 *       200:
 *         description: Detail pembayaran
 */
import { Router } from 'express';
import { getPaymentById, getPaymentByOrder } from '../controllers/payment.controller';
import { authMiddleware, role } from '../middleware/auth.middleware';

const router = Router();

router.use(authMiddleware);

router.get('/order/:orderId', role('pembeli'), getPaymentByOrder);
router.get('/:id', getPaymentById);

export default router;
