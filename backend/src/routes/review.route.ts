import { Router } from 'express';
import { createReview, getReviews } from '../controllers/review.controller';
import { authMiddleware, role } from '../middleware/auth.middleware';

const router = Router();

router.get('/', getReviews);
router.post('/', authMiddleware, role('pembeli'), createReview);

export default router;
