/**
 * @openapi
 * /api/dashboard:
 *   get:
 *     tags: [Dashboard]
 *     summary: Statistik dashboard (khusus petani)
 *     security: [{ bearerAuth: [] }]
 *     responses:
 *       200:
 *         description: Data dashboard
 */
import { Router } from 'express';
import { authMiddleware, role } from '../middleware/auth.middleware';
import { getDashboard, getSalesChart } from '../controllers/dashboard.controller';

const router = Router();

router.get('/', authMiddleware, role('petani'), getDashboard);
router.get('/sales-chart', authMiddleware, role('petani'), getSalesChart);

export default router;
