import pool from '../config/db';
import { Request, Response } from 'express';
import { AuthRequest } from '../middleware/auth.middleware';

export const getFarmerProfile = async (req: Request, res: Response) => {
  const { userId } = req.params;
  const id = Number(userId);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ error: 'ID petani tidak valid' });
    return;
  }
  try {
    const user = await pool.query(
      `SELECT id, nama, email, no_hp, alamat, profile_image, created_at
       FROM users WHERE id = $1 AND role = 'petani'`,
      [id],
    );
    if (user.rows.length === 0) {
      res.status(404).json({ error: 'Petani tidak ditemukan' });
      return;
    }

    const profile = await pool.query(
      `SELECT bio, lokasi, village, farming_experience, farm_area,
              farming_method, foto_cover, galeri, verified,
              created_at, updated_at
       FROM farmer_profiles WHERE user_id = $1`,
      [id],
    );
    res.status(200).json({
      farmer: { ...user.rows[0], id: Number(user.rows[0].id) },
      farmerProfile: profile.rows.length ? profile.rows[0] : null,
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const updateFarmerProfile = async (req: AuthRequest, res: Response) => {
  const { userId } = req.params;
  const id = Number(userId);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ error: 'ID petani tidak valid' });
    return;
  }
  if (!req.user || Number(req.user.id) !== id || req.user.role !== 'petani') {
    res.status(403).json({ error: 'Hanya pemilik profil petani yang dapat mengubahnya' });
    return;
  }

  const {
    nama, nama_toko, no_hp, alamat,
    bio, deskripsi, lokasi, village, farming_experience, farm_area,
    farming_method, foto_cover,
  } = req.body as any;

  // Mobile mengirim nama_toko/deskripsi; backend lama memakai nama/bio.
  const displayName = nama ?? nama_toko;
  const bioValue = bio ?? deskripsi;

  const client = await pool.connect();
  try {
    await client.query('BEGIN');

    if (displayName !== undefined || no_hp !== undefined || alamat !== undefined) {
      await client.query(
        `UPDATE users
         SET nama = COALESCE($1, nama),
             no_hp = COALESCE($2, no_hp),
             alamat = COALESCE($3, alamat),
             updated_at = NOW()
         WHERE id = $4`,
        [displayName ?? null, no_hp ?? null, alamat ?? null, id],
      );
    }

    const existing = await client.query(
      'SELECT 1 FROM farmer_profiles WHERE user_id = $1',
      [id],
    );
    if (existing.rows.length === 0) {
      await client.query(
        `INSERT INTO farmer_profiles (user_id, bio, lokasi, village,
                 farming_experience, farm_area, farming_method, foto_cover)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8)`,
        [id, bioValue ?? null, lokasi ?? null, village ?? null, farming_experience ?? null,
          farm_area ?? null, farming_method ?? null, foto_cover ?? null],
      );
    } else {
      await client.query(
        `UPDATE farmer_profiles
         SET bio = COALESCE($1, bio),
             lokasi = COALESCE($2, lokasi),
             village = COALESCE($3, village),
             farming_experience = COALESCE($4, farming_experience),
             farm_area = COALESCE($5, farm_area),
             farming_method = COALESCE($6, farming_method),
             foto_cover = COALESCE($7, foto_cover),
             updated_at = NOW()
         WHERE user_id = $8`,
        [bioValue ?? null, lokasi ?? null, village ?? null, farming_experience ?? null,
          farm_area ?? null, farming_method ?? null, foto_cover ?? null, id],
      );
    }

    await client.query('COMMIT');
    res.status(200).json({ message: 'Profil toko berhasil diperbarui' });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const listFarmerProducts = async (req: Request, res: Response) => {
  const farmerId = Number(req.query.farmer_id);
  if (!Number.isInteger(farmerId) || farmerId <= 0) {
    res.status(400).json({ error: 'farmer_id tidak valid' });
    return;
  }
  try {
    const result = await pool.query(
      `SELECT * FROM products WHERE farmer_id = $1 ORDER BY created_at DESC`,
      [farmerId],
    );
    res.status(200).json({ products: result.rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};