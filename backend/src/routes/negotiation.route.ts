import { Router } from 'express';
import {
  createNegotiation,
  getNegotiations,
  getNegotiationById,
  counterNegotiation,
  acceptNegotiation,
  rejectNegotiation,
  cancelNegotiation,
  addNegotiationToCart,
} from '../controllers/negotiation.controller';
import { authMiddleware, role } from '../middleware/auth.middleware';

const router = Router();

router.use(authMiddleware);

router.post('/', role('pembeli'), createNegotiation);
router.get('/', getNegotiations);
router.get('/:id', getNegotiationById);
router.post('/:id/counter', counterNegotiation);
router.patch('/:id/accept', acceptNegotiation);
router.patch('/:id/reject', rejectNegotiation);
router.patch('/:id/cancel', role('pembeli'), cancelNegotiation);
router.post('/:id/add-to-cart', role('pembeli'), addNegotiationToCart);

export default router;
