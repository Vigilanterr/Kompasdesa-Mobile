import pool from "../config/db";
import { Request, Response } from "express";
import { AuthRequest } from "../middleware/auth.middleware";
import { productIdSchema, productSchema } from "../validations/product.validations";
import { uploadImage } from "../config/cloudinary";

let ratingColumnCheck: Promise<boolean> | null = null;
const hasRatingColumn = (): Promise<boolean> => {
  if (!ratingColumnCheck) {
    ratingColumnCheck = pool
      .query(`SELECT 1 FROM information_schema.columns WHERE table_name = 'products' AND column_name = 'rating'`)
      .then((result) => result.rows.length > 0)
      .catch(() => false);
  }
  return ratingColumnCheck;
};

// ponytail: schema probes cached for process lifetime; re-check needed if migrations apply at runtime
let schemaCheck: Promise<{ farmerProfiles: boolean; isPublished: boolean; rating: boolean }> | null = null;
const hasSchema = () => {
  if (!schemaCheck) {
    schemaCheck = Promise.all([
      pool
        .query(`SELECT 1 FROM information_schema.tables WHERE table_name = 'farmer_profiles'`)
        .then((r) => r.rows.length > 0)
        .catch(() => false),
      pool
        .query(`SELECT 1 FROM information_schema.columns WHERE table_name = 'products' AND column_name = 'is_published'`)
        .then((r) => r.rows.length > 0)
        .catch(() => false),
      hasRatingColumn(),
    ]).then(([farmerProfiles, isPublished, rating]) => ({ farmerProfiles, isPublished, rating }));
  }
  return schemaCheck;
};

export const createProduct = async (req: AuthRequest, res: Response) => {
  const parsed = productSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Input tidak valid" });
    return;
  }
  if (
    parsed.data.min_price != null &&
    parsed.data.max_price != null &&
    parsed.data.max_price < parsed.data.min_price
  ) {
    res.status(400).json({ error: "Harga maksimum harus >= harga minimum" });
    return;
  }

  const {
    category_id,
    nama_produk,
    deskripsi,
    harga,
    stok,
    berat_gram,
    satuan,
    foto_produk,
    foto_tambahan = [],
    status = 'ready',
    min_price,
    max_price,
    fixed_price,
    min_weight_for_nego,
    quality,
    is_published,
    lokasi,
  } = parsed.data;

  try {
    const fotoUrl = foto_produk.startsWith('data:image')
      ? await uploadImage(foto_produk, 'kompasdesa/products')
      : foto_produk;

    const result = await pool.query(
      `INSERT INTO products
         (farmer_id, category_id, nama_produk, deskripsi, harga, stok, berat_gram, satuan,
          foto_produk, foto_tambahan, status, min_price, max_price, fixed_price, min_weight_for_nego,
          quality, is_published, lokasi)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18)
       RETURNING *`,
      [
        req.user!.id,
        category_id,
        nama_produk,
        deskripsi,
        harga,
        stok,
        berat_gram ?? null,
        satuan,
        fotoUrl,
        JSON.stringify(foto_tambahan),
        status,
        min_price ?? null,
        max_price ?? null,
        fixed_price ?? null,
        min_weight_for_nego ?? null,
        quality ?? null,
        is_published ?? true,
        lokasi ?? null,
      ]
    );
    res.status(201).json({ message: "Produk berhasil dibuat", product: result.rows[0] });
  } catch (error: any) {
    console.error('Error creating product:', error?.message ?? error);
    if (error?.code === '23503') {
      // foreign_key_violation — category_id not found
      res.status(400).json({ error: 'Kategori tidak ditemukan' });
      return;
    }
    res.status(500).json({ error: "Terjadi kesalahan pada server saat menyimpan produk" });
  }
};

// 032-034 kolom baru (komoditas/berat/notes) belum tentu sudah diterapkan di DB
// hasSchema() akan otomatis menyesuaikan query jika kolom/table belum ada

export const getProducts = async (req: Request, res: Response) => {
  const q = req.query;
  const conditions: string[] = [];
  const params: any[] = [];
  const add = (value: unknown, clause: (p: number) => string) => {
    if (value === undefined || value === null || value === '') return;
    params.push(value);
    conditions.push(clause(params.length));
  };

  add(q.search, (p) => `p.nama_produk ILIKE '%' || $${p} || '%'`);
  add(q.category_id, (p) => `p.category_id = $${p}`);
  add(q.farmer_id, (p) => `p.farmer_id = $${p}`);
  add(q.min_price, (p) => `p.harga >= $${p}`);
  add(q.max_price, (p) => `p.harga <= $${p}`);
  add(q.status, (p) => `p.status = $${p}`);
  const schema = await hasSchema();
  if (schema.isPublished) conditions.push('p.is_published = TRUE');
  if (q.location) {
    params.push(q.location);
    const p = params.length;
    conditions.push(
      schema.farmerProfiles
        ? `COALESCE(NULLIF(fp.lokasi, ''), u.alamat, '') ILIKE '%' || $${p} || '%'`
        : `COALESCE(u.alamat, '') ILIKE '%' || $${p} || '%'`
    );
  }

  const supportsRating = schema.rating;
  if (supportsRating && q.min_rating !== undefined) add(q.min_rating, (p) => `p.rating >= $${p}`);

  const sorts: Record<string, string> = {
    newest: 'p.created_at DESC',
    price_asc: 'p.harga ASC',
    price_desc: 'p.harga DESC',
    ...(supportsRating
      ? { rating: 'p.rating DESC, p.created_at DESC' }
      : {}),
  };
  const orderBy = sorts[q.sort?.toString() ?? ''] ?? sorts.newest;
  // Build FROM / SELECT conditionally based on schema check
  const hasFarmerProfiles = schema.farmerProfiles;
  const from = hasFarmerProfiles
    ? `FROM products p LEFT JOIN users u ON u.id = p.farmer_id LEFT JOIN farmer_profiles fp ON fp.user_id = p.farmer_id`
    : `FROM products p LEFT JOIN users u ON u.id = p.farmer_id`;
  const selectList = hasFarmerProfiles
    ? `p.*, u.nama AS farmer_nama, COALESCE(fp.lokasi, u.alamat, '') AS lokasi`
    : `p.*, u.nama AS farmer_nama, u.alamat AS lokasi`;

  const pageRaw = Number(q.page);
  const limitRaw = Number(q.limit);
  const page = Number.isInteger(pageRaw) && pageRaw > 0 ? pageRaw : 1;
  const perPage = Number.isInteger(limitRaw) && limitRaw > 0 ? Math.min(limitRaw, 50) : 50;

  const where = conditions.length ? `WHERE ${conditions.join(' AND ')}` : '';

  try {
    const [result, count] = await Promise.all([
      pool.query(
        `SELECT ${selectList} ${from} ${where} ORDER BY ${orderBy} LIMIT $${params.length + 1} OFFSET $${params.length + 2}`,
        [...params, perPage, (page - 1) * perPage],
      ),
      pool.query(`SELECT COUNT(*)::int AS total ${from} ${where}`, params),
    ]);
    res.status(200).json({
      products: result.rows,
      total: count.rows[0].total,
      page,
      per_page: perPage,
      has_more: page * perPage < count.rows[0].total,
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: "Terjadi kesalahan pada server" });
  }
};

export const getProductById = async (req: Request, res: Response) => {
  const parsed = productIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: "ID tidak valid" });
    return;
  }

  try {
    const schema = await hasSchema();
    const ratingCols = schema.rating
      ? `, p.rating AS rating_rata_rata, p.review_count AS jumlah_ulasan`
      : '';
    const result = await pool.query(
      `SELECT p.*, u.nama AS farmer_nama${ratingCols}
       FROM products p
       LEFT JOIN users u ON u.id = p.farmer_id
       WHERE p.id = $1`,
      [parsed.data.id],
    );
    if (result.rows.length === 0) {
      res.status(404).json({ error: "Produk tidak ditemukan" });
      return;
    }
    res.status(200).json({ product: result.rows[0] });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: "Terjadi kesalahan pada server" });
  }
};

export const updateProduct = async (req: AuthRequest, res: Response) => {
  const idParsed = productIdSchema.safeParse(req.params);
  const bodyParsed = productSchema.partial().safeParse(req.body);
  if (!idParsed.success || !bodyParsed.success) {
    res.status(400).json({ error: "Input tidak valid" });
    return;
  }
  if (
    bodyParsed.data.min_price != null &&
    bodyParsed.data.max_price != null &&
    bodyParsed.data.max_price < bodyParsed.data.min_price
  ) {
    res.status(400).json({ error: "Harga maksimum harus >= harga minimum" });
    return;
  }

  const fields = Object.keys(bodyParsed.data);
  if (fields.length === 0) {
    res.status(400).json({ error: "Tidak ada field yang diupdate" });
    return;
  }

  try {
    const existing = await pool.query("SELECT * FROM products WHERE id = $1", [idParsed.data.id]);
    if (existing.rows.length === 0) {
      res.status(404).json({ error: "Produk tidak ditemukan" });
      return;
    }
    if (Number(existing.rows[0].farmer_id) !== Number(req.user!.id)) {
      res.status(403).json({ error: "Bukan produk milik Anda" });
      return;
    }

    let newFoto = existing.rows[0].foto_produk;
    const setClauses: string[] = [];
    const values: any[] = [idParsed.data.id];

    for (const f of fields) {
      if (f === 'foto_produk') {
        const raw = bodyParsed.data[f] as string;
        newFoto = raw.startsWith('data:image')
          ? await uploadImage(raw, 'kompasdesa/products')
          : raw;
        setClauses.push(`foto_produk = $${values.length + 1}`);
        values.push(newFoto);
      } else if (f === 'foto_tambahan') {
        setClauses.push(`foto_tambahan = $${values.length + 1}`);
        values.push(
          JSON.stringify(bodyParsed.data.foto_tambahan ?? [])
        );
      } else if (f === 'status') {
        const s = bodyParsed.data[f] as string;
        if (s !== 'ready' && s !== 'sold_out') {
          res.status(400).json({ error: "Status harus 'ready' atau 'sold_out'" });
          return;
        }
        setClauses.push(`${f} = $${values.length + 1}`);
        values.push(s);
      } else {
        setClauses.push(`${f} = $${values.length + 1}`);
        values.push(bodyParsed.data[f as keyof typeof bodyParsed.data]);
      }
    }

    // Only auto-deduce status from stock if status is NOT explicitly being updated
    if (fields.includes('stok') && !fields.includes('status')) {
      const newStok = Number(bodyParsed.data.stok);
      setClauses.push(`status = CASE WHEN $${values.length + 1} > 0 THEN 'ready' ELSE 'sold_out' END`);
      values.push(newStok);
    }

    const result = await pool.query(
      `UPDATE products SET ${setClauses.join(", ")}, updated_at = NOW() WHERE id = $1 RETURNING *`,
      values
    );
    res.status(200).json({ message: "Produk berhasil diupdate", product: result.rows[0] });
  } catch (error: any) {
    console.error('Error updating product:', error?.message ?? error);
    res.status(500).json({ error: "Terjadi kesalahan pada server saat memperbarui produk" });
  }
};

export const uploadProductPhoto = async (req: AuthRequest, res: Response) => {
  const { image } = req.body as any;
  if (!image || typeof image !== 'string' || !image.startsWith('data:image')) {
    res.status(400).json({ error: 'Foto dalam format base64 wajib diunggah' });
    return;
  }
  try {
    const imageUrl = await uploadImage(image, 'kompasdesa/products');
    res.status(200).json({ message: 'Foto produk berhasil diupload', imageUrl });
  } catch (error: any) {
    console.error('Error uploading product photo:', error?.message ?? error);
    const message = (error as any)?.message ?? 'Gagal mengupload foto ke Cloudinary';
    res.status(502).json({ error: 'Cloudinary: ' + message });
  }
};

export const deleteProduct = async (req: AuthRequest, res: Response) => {
  const parsed = productIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: "ID tidak valid" });
    return;
  }

  try {
    const existing = await pool.query("SELECT * FROM products WHERE id = $1", [parsed.data.id]);
    if (existing.rows.length === 0) {
      res.status(404).json({ error: "Produk tidak ditemukan" });
      return;
    }
    if (Number(existing.rows[0].farmer_id) !== Number(req.user!.id)) {
      res.status(403).json({ error: "Bukan produk milik Anda" });
      return;
    }

    await pool.query("DELETE FROM products WHERE id = $1", [parsed.data.id]);
    res.status(200).json({ message: "Produk berhasil dihapus" });
  } catch (error: any) {
    console.error('Error deleting product:', error?.message ?? error);
    res.status(500).json({ error: "Terjadi kesalahan pada server saat menghapus produk" });
  }
};