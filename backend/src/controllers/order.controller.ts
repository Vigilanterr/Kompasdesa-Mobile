import { Response } from 'express';
import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import { createOrderSchema, updateOrderStatusSchema, orderIdSchema } from '../validations/order.validations';
import { notify } from '../services/notification.service';
import { computeServiceFee, SERVICE_FEE_RATE } from '../config/service_fee';
import { shippingService } from '../services/shipping.service';

export const createOrder = async (req: AuthRequest, res: Response) => {
  const parsed = createOrderSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  const buyerId = req.user!.id;
  // Alamat tidak lagi wajib. Snapshot hanya disimpan bila memang dikirim
  // (pelanggan lama); pesanan baru tanpa alamat tetap tersimpan dengan ''.
  const { item_ids } = parsed.data;
  const alamat_pengiriman = parsed.data.alamat_pengiriman ?? '';
  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    // Kunci cart untuk mencegah checkout ganda yang saling menimpa
    const cartResult = await client.query('SELECT id FROM carts WHERE buyer_id = $1 FOR UPDATE', [buyerId]);
    if (cartResult.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Keranjang tidak ditemukan' });
      return;
    }

    const cartId = cartResult.rows[0].id;

    // Ambil item yang dipilih (atau seluruh keranjang bila item_ids kosong)
    const itemCondition = item_ids
      ? 'AND ci.id = ANY($2::bigint[])'
      : '';
    const itemsResult = await client.query(
      `SELECT ci.*, p.farmer_id, p.harga, p.stok, p.status, p.nama_produk,
              COALESCE(ci.harga_satuan, p.harga) AS harga_efektif
       FROM cart_items ci
       JOIN products p ON ci.product_id = p.id
       WHERE ci.cart_id = $1 ${itemCondition}`,
      item_ids ? [cartId, item_ids] : [cartId]
    );

    if (itemsResult.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Keranjang kosong' });
      return;
    }

    // Validasi ulang stok & status dengan lock baris produk
    for (const item of itemsResult.rows) {
      const locked = await client.query(
        'SELECT stok, status FROM products WHERE id = $1 FOR UPDATE',
        [item.product_id]
      );
      if (locked.rows.length === 0 || locked.rows[0].status === 'sold_out') {
        await client.query('ROLLBACK');
        res.status(400).json({ error: `Produk ${item.nama_produk} sedang tidak tersedia` });
        return;
      }
      if (Number(locked.rows[0].stok) < Number(item.jumlah)) {
        await client.query('ROLLBACK');
        res.status(400).json({ error: `Stok ${item.product_id} tidak mencukupi` });
        return;
      }
    }

    const orders: any[] = [];

    // Kelompokkan item berdasarkan farmer_id
    const farmers: Record<number, any[]> = {};
    for (const item of itemsResult.rows) {
      const fid = Number(item.farmer_id);
      if (!farmers[fid]) {
        farmers[fid] = [];
      }
      farmers[fid].push(item);
    }

    // Origin city ids per farmer; required for expedition, not for self-pickup.
    const originResult = await client.query(
      `SELECT farmer_id, rajaongkir_origin_id FROM farmer_pickup_addresses
       WHERE farmer_id = ANY($1::bigint[]) AND rajaongkir_origin_id IS NOT NULL`,
      [Object.keys(farmers).map((k) => Number(k))]
    );
    const origins = new Map<number, number>();
    for (const row of originResult.rows) {
      origins.set(Number(row.farmer_id), Number(row.rajaongkir_origin_id));
    }
    const shippingByFarmer = new Map(
      (parsed.data.shipping ?? []).map((s) => [Number(s.farmer_id), s])
    );

    for (const farmerIdStr of Object.keys(farmers)) {
      const farmerId = Number(farmerIdStr);
      const farmerItems = farmers[farmerId];

      // Total memakai harga efektif (snapshot negosiasi bila ada)
      let subtotalProduk = 0;
      for (const item of farmerItems) {
        subtotalProduk += Number(item.harga_efektif) * Number(item.jumlah);
      }
      const serviceFeeAmount = computeServiceFee(subtotalProduk);
      const shipping = shippingByFarmer.get(farmerId);
      const method = shipping?.method ?? 'pickup';
      let shippingCost = 0;
      let courier: string | null = null;
      let service: string | null = null;
      let etd: string | null = null;
      let weightGram: number | null = null;
      let originCityId: number | null = null;
      let destinationCityId: number | null = null;

      if (method === 'expedition') {
        const fail = (error: string) => {
          client.query('ROLLBACK').catch(() => undefined);
          res.status(400).json({ error });
        };
        if (!shippingService.isProviderConfigured()) {
          fail('Layanan ekspedisi belum tersedia. Pilih ambil sendiri.');
          return;
        }
        originCityId = origins.get(farmerId) ?? null;
        destinationCityId = shipping?.destination_city_id ?? null;
        courier = shipping?.courier ?? null;
        service = shipping?.service ?? null;
        if (!originCityId || !destinationCityId || !courier || !service) {
          fail('Alamat pengambilan, kota tujuan, kurir, dan layanan wajib diisi.');
          return;
        }
        const weight = farmerItems.reduce(
          (sum, item) => sum + Number(item.berat_gram ?? 0) * Number(item.jumlah),
          0
        );
        if (weight <= 0) {
          fail('Berat produk belum diisi petani, ongkir tidak dapat dihitung.');
          return;
        }
        weightGram = weight;
        const options = await shippingService.costs({
          origin: originCityId,
          destination: destinationCityId,
          weightGram: weight,
          courier,
        });
        const selected = options.find(
          (o) =>
            o.courier === courier!.toLowerCase() &&
            o.service.toLowerCase() === service!.toLowerCase()
        );
        if (!selected) {
          fail('Layanan pengiriman tidak tersedia untuk rute dan berat ini.');
          return;
        }
        shippingCost = selected.cost;
        etd = selected.etd || null;
      }

      const totalHarga = subtotalProduk + serviceFeeAmount + shippingCost;

      // Buat pesanan baru
      const orderResult = await client.query(
        `INSERT INTO orders (
           buyer_id, farmer_id, alamat_pengiriman,
           subtotal_produk, service_fee_rate, service_fee_amount, shipping_cost,
           shipping_method, shipping_courier, shipping_service, shipping_eta,
           shipping_weight_gram, shipping_origin_city_id, shipping_destination_city_id,
           total_harga, status
         )
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, 'processing')
         RETURNING *`,
        [
          buyerId,
          farmerId,
          alamat_pengiriman,
          subtotalProduk.toFixed(2),
          SERVICE_FEE_RATE,
          serviceFeeAmount.toFixed(2),
          shippingCost.toFixed(2),
          method,
          courier,
          service,
          etd,
          weightGram,
          originCityId,
          destinationCityId,
          totalHarga.toFixed(2),
        ]
      );

      const order = orderResult.rows[0];
      orders.push(order);

      for (const item of farmerItems) {
        const subtotal = (Number(item.harga_efektif) * Number(item.jumlah)).toFixed(2);

        await client.query(
          `INSERT INTO order_items (order_id, product_id, nama_produk, jumlah, harga_satuan, subtotal)
           VALUES ($1, $2, $3, $4, $5, $6)`,
          [order.id, item.product_id, item.nama_produk, item.jumlah, item.harga_efektif, subtotal]
        );

        // Kurangi stok secara atomik (cart_items.jumlah bertipe NUMERIC)
        const stokUpdate = await client.query(
          'UPDATE products SET stok = stok - $1::numeric::int WHERE id = $2 AND stok >= $1::numeric::int',
          [item.jumlah, item.product_id]
        );
        if (stokUpdate.rowCount === 0) {
          await client.query('ROLLBACK');
          res.status(400).json({ error: `Stok ${item.product_id} tidak mencukupi` });
          return;
        }

        // Update status produk otomatis: stok habis → sold_out
        await client.query(
          `UPDATE products SET status = (CASE WHEN stok = 0 THEN 'sold_out' ELSE 'ready' END)::product_status WHERE id = $1`,
          [item.product_id]
        );
      }
    }

    // Hapus hanya item yang sudah diproses
    if (item_ids) {
      await client.query(
        'DELETE FROM cart_items WHERE cart_id = $1 AND id = ANY($2::bigint[])',
        [cartId, item_ids]
      );
    } else {
      await client.query('DELETE FROM cart_items WHERE cart_id = $1', [cartId]);
    }
    await client.query('COMMIT');

    for (const order of orders) {
      await notify(Number(order.farmer_id), 'order', 'Pesanan baru masuk',
        `Ada pesanan baru #${order.id} dengan total ${order.total_harga}.`,
        { order_id: Number(order.id) });
    }

    res.status(201).json({
      message: 'Pesanan berhasil dibuat',
      orders,
    });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};

export const getOrders = async (req: AuthRequest, res: Response) => {
  const userId = req.user!.id;
  const role = req.user!.role;

  try {
    let query: string;
    let params: any[];

    if (role === 'pembeli') {
      query = `SELECT o.*, u.nama AS farmer_nama
               FROM orders o
               JOIN users u ON o.farmer_id = u.id
               WHERE o.buyer_id = $1
               ORDER BY o.created_at DESC`;
      params = [userId];
    } else {
      query = `SELECT o.*, u.nama AS buyer_nama
               FROM orders o
               JOIN users u ON o.buyer_id = u.id
               WHERE o.farmer_id = $1
               ORDER BY o.created_at DESC`;
      params = [userId];
    }

    const result = await pool.query(query, params);
    res.status(200).json({ orders: result.rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getOrderById = async (req: AuthRequest, res: Response) => {
  const parsed = orderIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  const orderId = parsed.data.id;
  const userId = req.user!.id;

  try {
    const [orderResult, itemsResult] = await Promise.all([
      pool.query('SELECT * FROM orders WHERE id = $1', [orderId]),
      pool.query('SELECT * FROM order_items WHERE order_id = $1', [orderId]),
    ]);

    if (orderResult.rows.length === 0) {
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }

    const order = orderResult.rows[0];
    const isBuyer = Number(order.buyer_id) === Number(userId);
    const isFarmer = Number(order.farmer_id) === Number(userId);
    if (!isBuyer && !isFarmer) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }

    res.status(200).json({
      order: {
        ...order,
        items: itemsResult.rows,
      },
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const updateOrderStatus = async (req: AuthRequest, res: Response) => {
  const idParsed = orderIdSchema.safeParse(req.params);
  const bodyParsed = updateOrderStatusSchema.safeParse(req.body);

  if (!idParsed.success || !bodyParsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  try {
    const orderResult = await pool.query('SELECT farmer_id FROM orders WHERE id = $1', [idParsed.data.id]);
    if (orderResult.rows.length === 0) {
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }

    if (orderResult.rows[0].farmer_id !== req.user!.id) {
      res.status(403).json({ error: 'Hanya petani penjual yang dapat mengupdate status pesanan' });
      return;
    }

    const result = await pool.query(
      'UPDATE orders SET status = $1, updated_at = NOW() WHERE id = $2 RETURNING *',
      [bodyParsed.data.status, idParsed.data.id]
    );

    res.status(200).json({
      message: 'Status pesanan berhasil diupdate',
      order: result.rows[0],
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const cancelOrder = async (req: AuthRequest, res: Response) => {
  const parsed = orderIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  const orderId = parsed.data.id;
  const client = await pool.connect();

  try {
    await client.query('BEGIN');

    const orderResult = await client.query('SELECT buyer_id, status FROM orders WHERE id = $1', [orderId]);
    if (orderResult.rows.length === 0) {
      await client.query('ROLLBACK');
      res.status(404).json({ error: 'Pesanan tidak ditemukan' });
      return;
    }

    const order = orderResult.rows[0];
    if (Number(order.buyer_id) !== Number(req.user!.id)) {
      await client.query('ROLLBACK');
      res.status(403).json({ error: 'Hanya pembeli yang dapat membatalkan pesanan' });
      return;
    }

    if (!['pending', 'confirmed', 'processing'].includes(order.status)) {
      await client.query('ROLLBACK');
      res.status(400).json({ error: 'Pesanan yang sudah dikirim atau selesai tidak dapat dibatalkan' });
      return;
    }

    // Kembalikan stok ke produk
    const itemsResult = await client.query(
      'SELECT product_id, jumlah FROM order_items WHERE order_id = $1',
      [orderId]
    );

    for (const item of itemsResult.rows) {
      await client.query(
        'UPDATE products SET stok = stok + $1::numeric::int, status = (CASE WHEN stok + $1::numeric::int > 0 THEN \'ready\' ELSE \'sold_out\' END)::product_status WHERE id = $2',
        [item.jumlah, item.product_id]
      );
    }

    await client.query(
      "UPDATE orders SET status = 'cancelled', updated_at = NOW() WHERE id = $1",
      [orderId]
    );

    await client.query('COMMIT');
    res.status(200).json({ message: 'Pesanan berhasil dibatalkan' });
  } catch (error) {
    await client.query('ROLLBACK');
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  } finally {
    client.release();
  }
};
