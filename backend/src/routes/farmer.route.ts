import { Router } from 'express';
import { getFarmerProfile, updateFarmerProfile } from '../controllers/farmer.controller';
import { listFarmerProducts } from '../controllers/farmer.controller';

const router = Router();

// GET /api/farmers/profile/:userId — public, ambil profil toko petani
router.get('/profile/:userId', getFarmerProfile);

// PUT /api/farmers/profile/:userId — petani bisa update profilnya sendiri (cek ownership di controller)
router.put('/profile/:userId', updateFarmerProfile);

// GET /api/farmers/products?farmer_id=X — public, ambil produk petani
router.get('/products', listFarmerProducts);

export default router;
