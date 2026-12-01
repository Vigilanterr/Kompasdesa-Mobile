import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import { shippingService } from '../services/shipping.service';
import { z } from 'zod';

const cityQuerySchema = z.object({ q: z.string().min(2).max(100) });
const pickupSchema = z.object({
  alamat_lengkap: z.string().min(5),
  kota: z.string().min(2),
  provinsi: z.string().optional(),
  kode_pos: z.string().optional(),
  rajaongkir_origin_id: z.coerce.number().int().positive(),
});
const quoteSchema = z.object({
  destination_city_id: z.coerce.number().int().positive(),
  item_ids: z.array(z.coerce.number().int().positive()).min(1),
  courier: z.string().min(2).max(20).optional(),
});

export const getPickupAddress = async (req: AuthRequest, res: any) => {
  try {
    const result = await pool.query(
      `SELECT id, alamat_lengkap, kota, provinsi, kode_pos, rajaongkir_origin_id, updated_at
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
  const { alamat_lengkap, kota, provinsi, kode_pos, rajaongkir_origin_id } = parsed.data;
  try {
    const result = await pool.query(
      `INSERT INTO farmer_pickup_addresses (
         farmer_id, alamat_lengkap, kota, provinsi, kode_pos, rajaongkir_origin_id, is_primary
       ) VALUES ($1, $2, $3, $4, $5, $6, TRUE)
       ON CONFLICT (farmer_id) WHERE is_primary IS TRUE
       DO UPDATE SET alamat_lengkap = EXCLUDED.alamat_lengkap,
                     kota = EXCLUDED.kota,
                     provinsi = EXCLUDED.provinsi,
                     kode_pos = EXCLUDED.kode_pos,
                     rajaongkir_origin_id = EXCLUDED.rajaongkir_origin_id,
                     updated_at = NOW()
       RETURNING *`,
      [req.user!.id, alamat_lengkap, kota, provinsi ?? null, kode_pos ?? null, rajaongkir_origin_id]
    );
    res.status(200).json({ address: result.rows[0] });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Gagal menyimpan alamat pengambilan' });
  }
};

export const getStatus = (_req: AuthRequest, res: any) => {
  res.status(200).json({
    available: shippingService.isProviderConfigured(),
    couriers: shippingService.isProviderConfigured()
      ? (process.env.RAJAONGKIR_COURIERS || 'jne,tiki,pos').split(',').map((c) => c.trim().toLowerCase())
      : [],
  });
};

export const getCities = async (req: AuthRequest, res: any) => {
  const parsed = cityQuerySchema.safeParse(req.query);
  if (!parsed.success) {
    res.status(400).json({ error: 'Query kota minimal 2 karakter' });
    return;
  }
  if (!shippingService.isProviderConfigured()) {
    res.status(200).json({ available: false, cities: [] });
    return;
  }
  try {
    const cities = await shippingService.cities(parsed.data.q);
    res.status(200).json({ available: true, cities });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Gagal mengambil data kota dari provider pengiriman' });
  }
};

/** Sum real product weights for the selected cart items, grouped by farmer. */
export const getQuote = async (req: AuthRequest, res: any) => {
  const parsed = quoteSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }
  if (!shippingService.isProviderConfigured()) {
    res.status(200).json({ available: false, groups: [] });
    return;
  }
  try {
    const result = await pool.query(
      `SELECT ci.product_id, ci.jumlah, p.farmer_id, p.berat_gram
       FROM cart_items ci
       JOIN carts c ON c.id = ci.cart_id
       JOIN products p ON p.id = ci.product_id
       WHERE c.buyer_id = $1 AND ci.id = ANY($2::bigint[])`,
      [req.user!.id, parsed.data.item_ids]
    );
    const groups = new Map<number, { farmer_id: number; weight_gram: number }>();
    for (const row of result.rows) {
      const farmerId = Number(row.farmer_id);
      const weight = Number(row.berat_gram ?? 0) * Number(row.jumlah);
      if (!weight) {
        res.status(200).json({
          available: false,
          groups: [],
          error: 'berat_produk_belum_diisi',
        });
        return;
      }
      const current = groups.get(farmerId) ?? { farmer_id: farmerId, weight_gram: 0 };
      current.weight_gram += weight;
      groups.set(farmerId, current);
    }
    if (groups.size === 0) {
      res.status(400).json({ error: 'Item keranjang tidak ditemukan' });
      return;
    }
    const originResult = await pool.query(
      `SELECT farmer_id, rajaongkir_origin_id FROM farmer_pickup_addresses
       WHERE farmer_id = ANY($1::bigint[]) AND rajaongkir_origin_id IS NOT NULL`
    );
    const origins = new Map<number, number>();
    for (const row of originResult.rows) {
      origins.set(Number(row.farmer_id), Number(row.rajaongkir_origin_id));
    }
    const quoted: any[] = [];
    for (const group of groups.values()) {
      const origin = origins.get(group.farmer_id);
      if (!origin) {
        res.status(200).json({ available: false, groups: [], error: 'alamat_petani_belum_diisi' });
        return;
      }
      const options = await shippingService.costs({
        origin,
        destination: parsed.data.destination_city_id,
        weightGram: group.weight_gram,
        courier: parsed.data.courier,
      });
      quoted.push({ ...group, origin_city_id: origin, options });
    }
    res.status(200).json({ available: true, groups: quoted });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Gagal menghitung ongkir' });
  }
};
