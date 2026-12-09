import pool from '../config/db';
import { Response } from 'express';
import { AuthRequest } from '../middleware/auth.middleware';

const ownershipQuery = `SELECT 1 FROM products WHERE id = $1 AND farmer_id = $2`;

export const listHarvestSchedules = async (req: AuthRequest, res: Response) => {
  const queryFarmerId = req.query.farmer_id ? Number(req.query.farmer_id) : null;
  const authFarmerId = req.user?.id ?? null;
  const farmerId = queryFarmerId ?? authFarmerId;

  if (!Number.isInteger(farmerId)) {
    res.status(400).json({ error: 'farmer_id diperlukan' });
    return;
  }

  try {
    const result = await pool.query(
      `SELECT h.id, h.product_id, h.tanggal, h.estimasi_jumlah, h.status,
              h.catatan, h.created_at, h.updated_at,
              p.nama_produk, p.satuan, p.foto_produk
       FROM harvest_schedules h
       JOIN products p ON p.id = h.product_id
       WHERE h.farmer_id = $1
       ORDER BY h.tanggal ASC`,
      [farmerId],
    );
    res.status(200).json({ harvestSchedules: result.rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const createHarvestSchedule = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const { product_id, tanggal, estimasi_jumlah, status, catatan } = req.body as any;

  const productId = Number(product_id);
  const jumlah = Number(estimasi_jumlah);
  const tanggalParsed = tanggal ? new Date(tanggal) : null;
  if (!Number.isInteger(productId) || !jumlah || jumlah <= 0 || !tanggalParsed || isNaN(tanggalParsed.getTime())) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const owned = await client.query(ownershipQuery, [productId, farmerId]);
    if (owned.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Bukan produk milik Anda' });
      return;
    }
    const result = await client.query(
      `INSERT INTO harvest_schedules (farmer_id, product_id, tanggal, estimasi_jumlah, status, catatan)
       VALUES ($1, $2, $3::date, $4, $5, $6) RETURNING *`,
      [farmerId, productId, tanggalParsed.toISOString().slice(0, 10), jumlah, status ?? 'planned', catatan ?? null],
    );
    await client.query('COMMIT');
    res.status(201).json({ message: 'Jadwal panen dibuat', harvestSchedule: result.rows[0] });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const updateHarvestSchedule = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }
  const { tanggal, estimasi_jumlah, status, catatan, product_id } = req.body as any;
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const existing = await client.query('SELECT * FROM harvest_schedules WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Jadwal panen tidak ditemukan' });
      return;
    }
    if (Number(existing.rows[0].farmer_id) !== Number(farmerId)) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Bukan jadwal milik Anda' });
      return;
    }

    let newProduct = Number(existing.rows[0].product_id);
    if (product_id !== undefined) {
      newProduct = Number(product_id);
      const owned = await client.query(ownershipQuery, [newProduct, farmerId]);
      if (owned.rows.length === 0) {
        await client.query('ROLLBACK');
        res.status(403).json({ error: 'Bukan produk milik Anda' });
        return;
      }
    }

    let tanggalNew: string | null;
    if (tanggal === undefined) {
      tanggalNew = (existing.rows[0].tanggal as any);
    } else if (tanggal === null) {
      tanggalNew = null;
    } else {
      const d = new Date(tanggal);
      tanggalNew = isNaN(d.getTime()) ? null : d.toISOString().slice(0, 10);
    }
    const jumlahNew = estimasi_jumlah === undefined
      ? Number(existing.rows[0].estimasi_jumlah)
      : Number(estimasi_jumlah);

    if (tanggalNew === null || !jumlahNew || jumlahNew <= 0) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Tanggal dan estimasi jumlah wajib diisi' });
      return;
    }

    const result = await client.query(
      `UPDATE harvest_schedules
       SET tanggal = $1, estimasi_jumlah = $2, status = $3, catatan = $4,
           product_id = $5, updated_at = NOW()
       WHERE id = $6 RETURNING *`,
      [tanggalNew, jumlahNew, status ?? existing.rows[0].status, catatan ?? null, newProduct, id],
    );
    await client.query('COMMIT');
    res.status(200).json({ message: 'Jadwal panen diperbarui', harvestSchedule: result.rows[0] });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const deleteHarvestSchedule = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }
  try {
    const existing = await pool.query('SELECT farmer_id FROM harvest_schedules WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      res.status(404).json({ error: 'Jadwal panen tidak ditemukan' });
      return;
    }
    if (Number(existing.rows[0].farmer_id) !== Number(farmerId)) {
      res.status(403).json({ error: 'Bukan jadwal milik Anda' });
      return;
    }
    await pool.query('DELETE FROM harvest_schedules WHERE id = $1', [id]);
    res.status(200).json({ message: 'Jadwal panen dihapus' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};
