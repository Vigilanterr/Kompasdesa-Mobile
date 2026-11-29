import { Router } from 'express';
import {
  createHarvestSchedule,
  deleteHarvestSchedule,
  listHarvestSchedules,
  updateHarvestSchedule,
} from '../controllers/harvest.controller';
import { authMiddleware, role } from '../middleware/auth.middleware';

const router = Router();

// Baca: public (menerima ?farmer_id=X, atau auth user petani)
router.get('/', listHarvestSchedules);

// Tulis: hanya petani pemilik
router.use(authMiddleware, role('petani'));
router.post('/', createHarvestSchedule);
router.put('/:id', updateHarvestSchedule);
router.delete('/:id', deleteHarvestSchedule);

export default router;
