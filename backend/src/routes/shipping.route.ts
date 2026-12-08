import { Router } from 'express';
import { authMiddleware, role } from '../middleware/auth.middleware';
import {
  getPickupAddress,
  savePickupAddress,
  getStatus,
  getCities,
  getQuote,
} from '../controllers/shipping.controller';

const router = Router();
router.use(authMiddleware);
router.get('/status', getStatus);
router.get('/cities', getCities);
router.post('/quote', role('pembeli'), getQuote);
router.get('/pickup-address', role('petani'), getPickupAddress);
router.put('/pickup-address', role('petani'), savePickupAddress);

export default router;
