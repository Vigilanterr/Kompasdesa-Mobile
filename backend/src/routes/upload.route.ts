import { Router } from 'express';
import { authMiddleware } from '../middleware/auth.middleware';
import { uploadGenericPhoto } from '../controllers/upload.controller';

const router = Router();

router.use(authMiddleware);
router.post('/', uploadGenericPhoto);

export default router;