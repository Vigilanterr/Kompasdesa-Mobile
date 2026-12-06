import { Router } from 'express';
import { authMiddleware, optionalAuth, role } from '../middleware/auth.middleware';
import { getFarmerProfile, updateFarmerProfile, listFarmerProducts } from '../controllers/farmer.controller';
import {
  createNote,
  deleteNote,
  getAchievements,
  getAnalytics,
  getBuyers,
  getPriceHistory,
  getSales,
  getSalesTarget,
  listNotes,
  listPriceCommodities,
  updateNote,
  upsertSalesTarget,
} from '../controllers/farmer.features.controller';

const router = Router();

// Publik
router.get('/profile/:userId', getFarmerProfile);
router.get('/products', optionalAuth, listFarmerProducts);

// Khusus petani yang login
router.use(authMiddleware, role('petani'));
router.put('/profile/:userId', updateFarmerProfile);

router.get('/analytics', getAnalytics);
router.get('/sales', getSales);
router.get('/buyers', getBuyers);

router.get('/price-history', listPriceCommodities);
router.get('/price-history/:productId', getPriceHistory);

router.get('/achievements', getAchievements);

router.get('/sales-target', getSalesTarget);
router.put('/sales-target', upsertSalesTarget);

router.get('/notes', listNotes);
router.post('/notes', createNote);
router.put('/notes/:id', updateNote);
router.delete('/notes/:id', deleteNote);

export default router;
