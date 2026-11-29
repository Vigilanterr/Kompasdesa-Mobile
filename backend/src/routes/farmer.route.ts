import { Router } from 'express';
import { authMiddleware, role } from '../middleware/auth.middleware';
import { getFarmerProfile, updateFarmerProfile, listFarmerProducts } from '../controllers/farmer.controller';

const router = Router();

// GET /api/farmers/profile/:userId — public, ambil profil toko petani
router.get('/profile/:userId', getFarmerProfile);

// GET /api/farmers/products?farmer_id=X — public, ambil produk petani
router.get('/products', listFarmerProducts);

// PUT /api/farmers/profile/:userId — petani harus login, role & ownership dicek di controller
router.use(authMiddleware);
router.put('/profile/:userId', role('petani'), updateFarmerProfile);

export default router;