import { Response } from 'express';
import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';

const num = (value: unknown) => Number(value ?? 0);
const monthLabel = (value: string) => {
  const [year, month] = value.split('-');
  const names = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  return `${names[Number(month) - 1] ?? month} ${year?.slice(2)}`;
};

const salesChart = async (farmerId: number, months: number) => {
  const span = Math.min(Math.max(months, 1), 24) - 1;
  const result = await pool.query(
    `WITH months AS (
       SELECT generate_series(
         date_trunc('month', NOW()) - ($2 || ' months')::interval,
         date_trunc('month', NOW()),
         interval '1 month'
       ) AS m
     )
     SELECT to_char(m, 'YYYY-MM') AS label,
            COALESCE(SUM(o.total_harga) FILTER (WHERE o.status = 'completed'), 0) AS revenue,
            COUNT(o.id) FILTER (WHERE o.status = 'completed') AS orders
     FROM months
     LEFT JOIN orders o
       ON o.farmer_id = $1 AND date_trunc('month', o.created_at) = m
     GROUP BY m
     ORDER BY m`,
    [farmerId, span],
  );
  return result.rows.map((row: any) => ({
    label: monthLabel(String(row.label)),
    key: row.label,
    revenue: num(row.revenue),
    orders: num(row.orders),
  }));
};

const topProducts = async (farmerId: number, limit = 5) => {
  const result = await pool.query(
    `SELECT p.id, p.nama_produk, p.foto_produk, p.satuan,
            COALESCE(SUM(oi.jumlah), 0) AS sold,
            COALESCE(SUM(oi.subtotal), 0) AS revenue
     FROM order_items oi
     JOIN orders o ON o.id = oi.order_id
     JOIN products p ON p.id = oi.product_id
     WHERE o.farmer_id = $1 AND o.status = 'completed'
     GROUP BY p.id
     ORDER BY revenue DESC
     LIMIT $2`,
    [farmerId, limit],
  );
  return result.rows.map((row: any) => ({
    id: num(row.id),
    nama_produk: row.nama_produk,
    foto_produk: row.foto_produk,
    satuan: row.satuan,
    sold: num(row.sold),
    revenue: num(row.revenue),
  }));
};

const targetRow = async (farmerId: number) => {
  try {
    const result = await pool.query(
      `SELECT id, periode, target_amount, start_date, end_date
       FROM sales_targets
       WHERE farmer_id = $1
       ORDER BY end_date DESC, id DESC
       LIMIT 1`,
      [farmerId],
    );
    if (result.rows.length === 0) return null;
    const row: any = result.rows[0];
    const achievedResult = await pool.query(
      `SELECT COALESCE(SUM(total_harga), 0) AS achieved
       FROM orders
       WHERE farmer_id = $1 AND status = 'completed'
         AND created_at::date BETWEEN $2::date AND $3::date`,
      [farmerId, row.start_date, row.end_date],
    );
    const achieved = num(achievedResult.rows[0]?.achieved);
    const target = num(row.target_amount);
    return {
      id: num(row.id),
      periode: row.periode,
      target_amount: target,
      start_date: row.start_date,
      end_date: row.end_date,
      achieved,
      progress: target > 0 ? Math.min((achieved / target) * 100, 100) : 0,
      remaining: Math.max(target - achieved, 0),
    };
  } catch {
    return null;
  }
};

export const getAnalytics = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const months = Number(req.query.months ?? 6);
  try {
    const [overview, orders, chart, categories, buyers, top] = await Promise.all([
      pool.query(
        `SELECT COUNT(*) AS total_products,
                COUNT(*) FILTER (WHERE stok <= 10) AS low_stock_products,
                COALESCE(AVG(rating), 0) AS avg_rating
         FROM products WHERE farmer_id = $1`,
        [farmerId],
      ),
      pool.query(
        `SELECT COUNT(*) AS total_orders,
                COUNT(*) FILTER (WHERE status = 'completed') AS completed_orders,
                COUNT(*) FILTER (WHERE status = 'pending') AS pending_orders,
                COUNT(*) FILTER (WHERE status = 'processing') AS processing_orders,
                COUNT(*) FILTER (WHERE status = 'shipped') AS shipped_orders,
                COUNT(*) FILTER (WHERE status = 'cancelled') AS cancelled_orders,
                COUNT(DISTINCT buyer_id) AS total_buyers,
                COALESCE(SUM(total_harga) FILTER (WHERE status = 'completed'), 0) AS revenue
         FROM orders WHERE farmer_id = $1`,
        [farmerId],
      ),
      salesChart(farmerId, Number.isFinite(months) ? months : 6),
      pool.query(
        `SELECT COALESCE(c.nama_kategori, 'Lainnya') AS label,
                COALESCE(SUM(oi.subtotal), 0) AS value
         FROM order_items oi
         JOIN orders o ON o.id = oi.order_id
         JOIN products p ON p.id = oi.product_id
         LEFT JOIN categories c ON c.id = p.category_id
         WHERE o.farmer_id = $1 AND o.status = 'completed'
         GROUP BY c.nama_kategori
         ORDER BY value DESC
         LIMIT 6`,
        [farmerId],
      ),
      pool.query(
        `SELECT u.id, u.nama, u.profile_image,
                COUNT(o.id) AS total_orders,
                COALESCE(SUM(o.total_harga) FILTER (WHERE o.status = 'completed'), 0) AS total_spent
         FROM orders o
         JOIN users u ON u.id = o.buyer_id
         WHERE o.farmer_id = $1
         GROUP BY u.id
         ORDER BY total_spent DESC
         LIMIT 5`,
        [farmerId],
      ),
      topProducts(farmerId, 5),
    ]);

    const stats = overview.rows[0] ?? {};
    const orderStats = orders.rows[0] ?? {};
    const revenue = num(orderStats.revenue);
    const completed = num(orderStats.completed_orders);

    res.status(200).json({
      analytics: {
        summary: {
          revenue,
          total_orders: num(orderStats.total_orders),
          completed_orders: completed,
          pending_orders: num(orderStats.pending_orders),
          total_buyers: num(orderStats.total_buyers),
          total_products: num(stats.total_products),
          low_stock_products: num(stats.low_stock_products),
          avg_rating: num(stats.avg_rating),
          avg_order_value: completed > 0 ? revenue / completed : 0,
        },
        status_counts: {
          pending: num(orderStats.pending_orders),
          processing: num(orderStats.processing_orders),
          shipped: num(orderStats.shipped_orders),
          completed,
          cancelled: num(orderStats.cancelled_orders),
        },
        sales_chart: chart,
        category_distribution: categories.rows.map((row: any) => ({
          label: row.label,
          value: num(row.value),
        })),
        top_buyers: buyers.rows.map((row: any) => ({
          id: num(row.id),
          nama: row.nama,
          profile_image: row.profile_image,
          total_orders: num(row.total_orders),
          total_spent: num(row.total_spent),
        })),
        top_products: top,
      },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getSales = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const { status, search, from, to } = req.query as Record<string, string | undefined>;
  const params: any[] = [farmerId];
  const conditions = ['o.farmer_id = $1'];
  if (status && ['pending', 'confirmed', 'processing', 'shipped', 'completed', 'cancelled'].includes(status)) {
    params.push(status);
    conditions.push(`o.status = $${params.length}`);
  }
  if (from) {
    params.push(from);
    conditions.push(`o.created_at::date >= $${params.length}::date`);
  }
  if (to) {
    params.push(to);
    conditions.push(`o.created_at::date <= $${params.length}::date`);
  }
  if (search && search.trim()) {
    params.push(`%${search.trim()}%`);
    conditions.push(`(u.nama ILIKE $${params.length} OR o.id::text ILIKE $${params.length})`);
  }

  try {
    const result = await pool.query(
      `SELECT o.*, u.nama AS buyer_nama, u.profile_image AS buyer_image
       FROM orders o
       JOIN users u ON u.id = o.buyer_id
       WHERE ${conditions.join(' AND ')}
       ORDER BY o.created_at DESC
       LIMIT 200`,
      params,
    );
    const ids = result.rows.map((row: any) => Number(row.id));
    const items = ids.length
      ? await pool.query(
          `SELECT order_id, product_id, nama_produk, jumlah, harga_satuan, subtotal
           FROM order_items WHERE order_id = ANY($1::bigint[]) ORDER BY id`,
          [ids],
        )
      : { rows: [] as any[] };
    const byOrder = new Map<number, any[]>();
    for (const item of items.rows) {
      const key = Number(item.order_id);
      if (!byOrder.has(key)) byOrder.set(key, []);
      byOrder.get(key)!.push({
        product_id: num(item.product_id),
        nama_produk: item.nama_produk,
        jumlah: num(item.jumlah),
        harga_satuan: num(item.harga_satuan),
        subtotal: num(item.subtotal),
      });
    }
    const sales = result.rows.map((row: any) => ({
      ...row,
      id: num(row.id),
      total_harga: num(row.total_harga),
      subtotal_produk: num(row.subtotal_produk),
      shipping_cost: num(row.shipping_cost),
      service_fee_amount: num(row.service_fee_amount),
      items: byOrder.get(Number(row.id)) ?? [],
    }));
    res.status(200).json({ sales });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getBuyers = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const search = (req.query.search as string | undefined)?.trim();
  const params: any[] = [farmerId];
  let having = '';
  if (search) {
    params.push(`%${search}%`);
    having = `HAVING u.nama ILIKE $${params.length}`;
  }
  try {
    const result = await pool.query(
      `SELECT u.id, u.nama, u.email, u.no_hp, u.alamat, u.profile_image,
              COUNT(o.id) AS total_orders,
              COUNT(o.id) FILTER (WHERE o.status = 'completed') AS completed_orders,
              COUNT(o.id) FILTER (WHERE o.status = 'cancelled') AS cancelled_orders,
              COALESCE(SUM(o.total_harga) FILTER (WHERE o.status = 'completed'), 0) AS total_spent,
              MAX(o.created_at) AS last_order_at,
              MIN(o.created_at) AS first_order_at
       FROM orders o
       JOIN users u ON u.id = o.buyer_id
       WHERE o.farmer_id = $1
       GROUP BY u.id
       ${having}
       ORDER BY total_spent DESC, last_order_at DESC`,
      params,
    );
    res.status(200).json({
      buyers: result.rows.map((row: any) => ({
        id: num(row.id),
        nama: row.nama,
        email: row.email,
        no_hp: row.no_hp,
        alamat: row.alamat,
        profile_image: row.profile_image,
        total_orders: num(row.total_orders),
        completed_orders: num(row.completed_orders),
        cancelled_orders: num(row.cancelled_orders),
        total_spent: num(row.total_spent),
        last_order_at: row.last_order_at,
        first_order_at: row.first_order_at,
      })),
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const listPriceCommodities = async (req: AuthRequest, res: Response) => {
  try {
    const result = await pool.query(
      `SELECT p.id, p.nama_produk, p.harga, p.satuan, p.foto_produk,
              p.min_price, p.max_price, p.fixed_price
       FROM products p
       WHERE p.farmer_id = $1
       ORDER BY p.nama_produk ASC`,
      [req.user!.id],
    );
    res.status(200).json({ commodities: result.rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getPriceHistory = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const productId = Number(req.params.productId);
  if (!Number.isInteger(productId) || productId <= 0) {
    res.status(400).json({ error: 'ID produk tidak valid' });
    return;
  }
  try {
    const product = await pool.query(
      `SELECT id, nama_produk, harga, satuan, foto_produk, min_price, max_price, fixed_price
       FROM products WHERE id = $1 AND farmer_id = $2`,
      [productId, farmerId],
    );
    if (product.rows.length === 0) {
      res.status(404).json({ error: 'Produk tidak ditemukan' });
      return;
    }
    const history = await pool.query(
      `SELECT to_char(date_trunc('month', o.created_at), 'YYYY-MM') AS label,
              COALESCE(AVG(oi.harga_satuan), 0) AS avg_price,
              COALESCE(MIN(oi.harga_satuan), 0) AS min_price,
              COALESCE(MAX(oi.harga_satuan), 0) AS max_price,
              COALESCE(SUM(oi.jumlah), 0) AS total_quantity,
              COUNT(DISTINCT o.id) AS total_orders
       FROM order_items oi
       JOIN orders o ON o.id = oi.order_id
       WHERE oi.product_id = $1 AND o.farmer_id = $2 AND o.status = 'completed'
       GROUP BY 1 ORDER BY 1`,
      [productId, farmerId],
    );
    res.status(200).json({
      product: product.rows[0],
      history: history.rows.map((row: any) => ({
        label: monthLabel(String(row.label)),
        key: row.label,
        avg_price: num(row.avg_price),
        min_price: num(row.min_price),
        max_price: num(row.max_price),
        total_quantity: num(row.total_quantity),
        total_orders: num(row.total_orders),
      })),
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getAchievements = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  try {
    const [orders, products, harvests, chats, reviews, profile] = await Promise.all([
      pool.query(
        `SELECT COUNT(*) AS total_orders,
                COUNT(*) FILTER (WHERE status = 'completed') AS completed_orders,
                COALESCE(SUM(total_harga) FILTER (WHERE status = 'completed'), 0) AS revenue
         FROM orders WHERE farmer_id = $1`,
        [farmerId],
      ),
      pool.query(
        `SELECT COUNT(*) AS total_products,
                COUNT(*) FILTER (WHERE stok > 0) AS in_stock
         FROM products WHERE farmer_id = $1`,
        [farmerId],
      ),
      pool.query('SELECT COUNT(*) AS total FROM harvest_schedules WHERE farmer_id = $1', [farmerId]),
      pool.query('SELECT COUNT(*) AS total FROM chat_rooms WHERE farmer_id = $1', [farmerId]),
      pool.query(
        `SELECT COUNT(*) AS total, COALESCE(AVG(rating), 0) AS avg_rating
         FROM reviews WHERE farmer_id = $1`,
        [farmerId],
      ),
      pool.query(
        `SELECT bio, lokasi, foto_cover FROM farmer_profiles WHERE user_id = $1`,
        [farmerId],
      ),
    ]);

    const completed = num(orders.rows[0]?.completed_orders);
    const revenue = num(orders.rows[0]?.revenue);
    const productCount = num(products.rows[0]?.total_products);
    const harvestCount = num(harvests.rows[0]?.total);
    const chatCount = num(chats.rows[0]?.total);
    const reviewCount = num(reviews.rows[0]?.total);
    const avgRating = num(reviews.rows[0]?.avg_rating);
    const p: any = profile.rows[0] ?? {};

    const definitions = [
      { id: 'first_sale', title: 'Penjualan Pertama', description: 'Selesaikan pesanan pertama Anda.', icon: 'sale', progress: completed, target: 1, unit: 'pesanan' },
      { id: 'ten_sales', title: 'Penjual Andal', description: 'Selesaikan 10 pesanan.', icon: 'ten', progress: completed, target: 10, unit: 'pesanan' },
      { id: 'hundred_sales', title: 'Master Penjual', description: 'Selesaikan 100 pesanan.', icon: 'hundred', progress: completed, target: 100, unit: 'pesanan' },
      { id: 'revenue_1m', title: 'Omzet Pertama', description: 'Capai omzet Rp1.000.000.', icon: 'revenue', progress: revenue, target: 1000000, unit: 'rupiah' },
      { id: 'revenue_10m', title: 'Omzet Melimpah', description: 'Capai omzet Rp10.000.000.', icon: 'revenue', progress: revenue, target: 10000000, unit: 'rupiah' },
      { id: 'catalog_5', title: 'Katalog Lengkap', description: 'Punya 5 komoditas aktif.', icon: 'catalog', progress: productCount, target: 5, unit: 'komoditas' },
      { id: 'harvest_planner', title: 'Perencana Panen', description: 'Buat 3 jadwal panen.', icon: 'harvest', progress: harvestCount, target: 3, unit: 'jadwal' },
      { id: 'chat_active', title: 'Komunikatif', description: 'Terhubung dengan 5 pembeli via chat.', icon: 'chat', progress: chatCount, target: 5, unit: 'chat' },
      { id: 'top_rated', title: 'Rating Terbaik', description: 'Dapatkan 5 ulasan dengan rata-rata 4.5.', icon: 'star', progress: avgRating >= 4.5 ? reviewCount : 0, target: 5, unit: 'ulasan' },
      { id: 'complete_profile', title: 'Profil Lengkap', description: 'Lengkapi bio, lokasi, dan foto toko.', icon: 'profile', progress: [p.bio, p.lokasi, p.foto_cover].filter(Boolean).length, target: 3, unit: 'bagian' },
    ].map((item) => ({
      ...item,
      achieved: item.progress >= item.target,
      progress: Math.min(item.progress, item.target),
      percent: item.target > 0 ? Math.min((item.progress / item.target) * 100, 100) : 0,
    }));

    res.status(200).json({
      achievements: definitions,
      summary: {
        achieved: definitions.filter((item) => item.achieved).length,
        total: definitions.length,
      },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

const periodRange = (periode: string) => {
  const now = new Date();
  if (periode === 'yearly') {
    return {
      start: `${now.getFullYear()}-01-01`,
      end: `${now.getFullYear()}-12-31`,
    };
  }
  if (periode === 'quarterly') {
    const quarter = Math.floor(now.getMonth() / 3);
    const startMonth = quarter * 3;
    const endMonth = startMonth + 2;
    const start = new Date(now.getFullYear(), startMonth, 1);
    const end = new Date(now.getFullYear(), endMonth + 1, 0);
    const fmt = (d: Date) =>
      `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
    return { start: fmt(start), end: fmt(end) };
  }
  const start = new Date(now.getFullYear(), now.getMonth(), 1);
  const end = new Date(now.getFullYear(), now.getMonth() + 1, 0);
  const fmt = (d: Date) =>
    `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
  return { start: fmt(start), end: fmt(end) };
};

export const getSalesTarget = async (req: AuthRequest, res: Response) => {
  try {
    const target = await targetRow(req.user!.id);
    res.status(200).json({ target });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const upsertSalesTarget = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const { target_amount, periode, start_date, end_date } = req.body as any;
  const amount = Number(target_amount);
  const period = ['monthly', 'quarterly', 'yearly'].includes(periode) ? periode : 'monthly';
  if (!Number.isFinite(amount) || amount <= 0) {
    res.status(400).json({ error: 'Target harus lebih dari 0' });
    return;
  }
  const range = periodRange(period);
  const start = start_date ?? range.start;
  const end = end_date ?? range.end;
  try {
    await pool.query(
      `INSERT INTO sales_targets (farmer_id, periode, target_amount, start_date, end_date)
       VALUES ($1, $2, $3, $4::date, $5::date)
       ON CONFLICT (farmer_id, periode, start_date)
       DO UPDATE SET target_amount = EXCLUDED.target_amount,
                     end_date = EXCLUDED.end_date,
                     updated_at = NOW()`,
      [farmerId, period, amount, start, end],
    );
    const target = await targetRow(farmerId);
    res.status(200).json({ message: 'Target penjualan disimpan', target });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

const notePayload = (body: any) => {
  const judul = String(body.judul ?? '').trim();
  const catatan = String(body.catatan ?? '').trim();
  const tipe = ['catatan', 'panen', 'penjualan', 'biaya'].includes(body.tipe)
    ? body.tipe
    : 'catatan';
  const productId = body.product_id ? Number(body.product_id) : null;
  return { judul, catatan, tipe, productId };
};

export const listNotes = async (req: AuthRequest, res: Response) => {
  const { search, tipe } = req.query as Record<string, string | undefined>;
  const params: any[] = [req.user!.id];
  const conditions = ['n.farmer_id = $1'];
  if (search && search.trim()) {
    params.push(`%${search.trim()}%`);
    conditions.push(`(n.judul ILIKE $${params.length} OR n.catatan ILIKE $${params.length})`);
  }
  if (tipe && ['catatan', 'panen', 'penjualan', 'biaya'].includes(tipe)) {
    params.push(tipe);
    conditions.push(`n.tipe = $${params.length}`);
  }
  try {
    const result = await pool.query(
      `SELECT n.*, p.nama_produk
       FROM farmer_notes n
       LEFT JOIN products p ON p.id = n.product_id
       WHERE ${conditions.join(' AND ')}
       ORDER BY n.tanggal DESC, n.id DESC
       LIMIT 200`,
      params,
    );
    res.status(200).json({ notes: result.rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const createNote = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const { judul, catatan, tipe, productId } = notePayload(req.body);
  const tanggal = req.body.tanggal ?? new Date().toISOString().slice(0, 10);
  if (!judul || !catatan) {
    res.status(400).json({ error: 'Judul dan catatan wajib diisi' });
    return;
  }
  try {
    if (productId) {
      const owned = await pool.query(
        'SELECT 1 FROM products WHERE id = $1 AND farmer_id = $2',
        [productId, farmerId],
      );
      if (owned.rows.length === 0) {
        res.status(403).json({ error: 'Bukan produk milik Anda' });
        return;
      }
    }
    const result = await pool.query(
      `INSERT INTO farmer_notes (farmer_id, product_id, judul, catatan, tipe, tanggal)
       VALUES ($1, $2, $3, $4, $5, $6::date) RETURNING *`,
      [farmerId, productId, judul, catatan, tipe, tanggal],
    );
    res.status(201).json({ message: 'Catatan dibuat', note: result.rows[0] });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const updateNote = async (req: AuthRequest, res: Response) => {
  const farmerId = req.user!.id;
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }
  const { judul, catatan, tipe, productId } = notePayload(req.body);
  const tanggal = req.body.tanggal;
  if (!judul || !catatan) {
    res.status(400).json({ error: 'Judul dan catatan wajib diisi' });
    return;
  }
  try {
    const existing = await pool.query('SELECT farmer_id FROM farmer_notes WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      res.status(404).json({ error: 'Catatan tidak ditemukan' });
      return;
    }
    if (Number(existing.rows[0].farmer_id) !== farmerId) {
      res.status(403).json({ error: 'Bukan catatan milik Anda' });
      return;
    }
    if (productId) {
      const owned = await pool.query(
        'SELECT 1 FROM products WHERE id = $1 AND farmer_id = $2',
        [productId, farmerId],
      );
      if (owned.rows.length === 0) {
        res.status(403).json({ error: 'Bukan produk milik Anda' });
        return;
      }
    }
    const result = await pool.query(
      `UPDATE farmer_notes
       SET product_id = $1, judul = $2, catatan = $3, tipe = $4,
           tanggal = COALESCE($5::date, tanggal), updated_at = NOW()
       WHERE id = $6 RETURNING *`,
      [productId, judul, catatan, tipe, tanggal ?? null, id],
    );
    res.status(200).json({ message: 'Catatan diperbarui', note: result.rows[0] });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const deleteNote = async (req: AuthRequest, res: Response) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }
  try {
    const existing = await pool.query('SELECT farmer_id FROM farmer_notes WHERE id = $1', [id]);
    if (existing.rows.length === 0) {
      res.status(404).json({ error: 'Catatan tidak ditemukan' });
      return;
    }
    if (Number(existing.rows[0].farmer_id) !== req.user!.id) {
      res.status(403).json({ error: 'Bukan catatan milik Anda' });
      return;
    }
    await pool.query('DELETE FROM farmer_notes WHERE id = $1', [id]);
    res.status(200).json({ message: 'Catatan dihapus' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getDashboardExtras = async (farmerId: number) => {
  const [chart, top, recent, lowStock, harvest] = await Promise.all([
    salesChart(farmerId, 6),
    topProducts(farmerId, 5),
    pool.query(
      `SELECT o.id, o.total_harga, o.status, o.created_at, u.nama AS buyer_nama
       FROM orders o JOIN users u ON u.id = o.buyer_id
       WHERE o.farmer_id = $1 ORDER BY o.created_at DESC LIMIT 5`,
      [farmerId],
    ),
    pool.query(
      `SELECT id, nama_produk, stok, satuan, foto_produk, status
       FROM products WHERE farmer_id = $1 AND stok <= 10
       ORDER BY stok ASC LIMIT 5`,
      [farmerId],
    ),
    pool.query(
      `SELECT h.id, h.tanggal, h.estimasi_jumlah, h.status,
              p.nama_produk, p.satuan
       FROM harvest_schedules h
       JOIN products p ON p.id = h.product_id
       WHERE h.farmer_id = $1 AND h.tanggal >= CURRENT_DATE AND h.status = 'planned'
       ORDER BY h.tanggal ASC LIMIT 5`,
      [farmerId],
    ),
  ]);
  const target = await targetRow(farmerId);
  return {
    sales_chart: chart,
    top_products: top,
    recent_orders: recent.rows.map((row: any) => ({
      ...row,
      id: num(row.id),
      total_harga: num(row.total_harga),
    })),
    low_stock: lowStock.rows.map((row: any) => ({
      ...row,
      id: num(row.id),
      stok: num(row.stok),
    })),
    harvest_upcoming: harvest.rows.map((row: any) => ({
      ...row,
      id: num(row.id),
      estimasi_jumlah: num(row.estimasi_jumlah),
    })),
    target,
  };
};
