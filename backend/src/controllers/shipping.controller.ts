import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import { shippingService } from '../services/shipping.service';
import { z } from 'zod';

// RajaOngkir dihapus — hanya alamat pickup yang tersimpan.
const pickupSchema = z.object({
  alamat_lengkap: z.string().min(5),
  kota: z.string().min(2),
  provinsi: z.string().optional(),
  kode_pos: z.string().optional(),
});

export const getPickupAddress = async (req: AuthRequest, res: any) => {
  try {
    const result = await pool.query(
      `SELECT id, alamat_lengkap, kota, provinsi, kode_pos, updated_at
       FROM farmer_pickup_addresses WHERE farmer_id = $1 AND is_primary IS TRUE LIMIT 1`,
      [req.user!.id]
    );
    res.status(200).json({ address: result.rows[0] ?? null });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Gagal memuat alamat pengambilan' });
  }
};

export const savePickupAddress = async (req: AuthRequest, res: any) => {
  const parsed = pickupSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Alamat pengambilan tidak lengkap' });
    return;
  }
  const { alamat_lengkap, kota, provinsi, kode_pos } = parsed.data;
  try {
    const result = await pool.query(
      `INSERT INTO farmer_pickup_addresses (
         farmer_id, alamat_lengkap, kota, provinsi, kode_pos, is_primary
       ) VALUES ($1, $2, $3, $4, $5, TRUE)
       ON CONFLICT (farmer_id) WHERE is_primary IS TRUE
       DO UPDATE SET alamat_lengkap = EXCLUDED.alamat_lengkap,
                     kota = EXCLUDED.kota,
                     provinsi = EXCLUDED.provinsi,
                     kode_pos = EXCLUDED.kode_pos,
                     updated_at = NOW()
       RETURNING *`,
      [req.user!.id, alamat_lengkap, kota, provinsi ?? null, kode_pos ?? null]
    );
    res.status(200).json({ address: result.rows[0] });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Gagal menyimpan alamat pengambilan' });
  }
};

/**
 * RajaOngkir dihapus — ekspedisi otomatis tidak tersedia.
 * Endpoint dipertahankan agar client lama tidak error (HTTP 410 Gone
 * adalah opsi, namun 200 dengan available=false lebih aman untuk
 * backward-compatibilitas Flutter).
 */
export const getStatus = (_req: AuthRequest, res: any) => {
  res.status(200).json({
    available: shippingService.isProviderConfigured(), // false
    couriers: [],
  });
};

export const getCities = async (_req: AuthRequest, res: any) => {
  res.status(200).json({ available: false, cities: [] });
};

/**
 * Quote ongkir tidak lagi dihitung (RajaOngkir dihapus).
 * Selalu mengembalikan available=false dan groups kosong.
 */
export const getQuote = async (_req: AuthRequest, res: any) => {
  res.status(200).json({ available: false, groups: [] });
};
