import bcrypt from 'bcrypt';
import type { AddressInfo } from 'node:net';
import pool from '../src/config/db';

process.env.PORT = '0';
process.env.VERCEL = '1';

const assert = (condition: unknown, label: string) => {
  if (!condition) throw new Error(`GAGAL: ${label}`);
  console.log('OK  -', label);
};

const run = async () => {
  const stamp = Date.now();
  const suffix = stamp.toString().slice(-8);
  const email = (name: string) => `${name}-${suffix}@test.com`;
  const password = 'rahasia123';
  const hash = bcrypt.hashSync(password, 10);

  const inserted = await pool.query(
    `INSERT INTO users (nama, email, password, role) VALUES
      ('Test Pembeli', $1, $4, 'pembeli'),
      ('Test Petani', $2, $4, 'petani'),
      ('Test Pembeli Lain', $3, $4, 'pembeli')
     RETURNING id, email`,
    [email('buyer'), email('farmer'), email('buyer2'), hash]
  );
  const [buyer, farmer, buyer2] = inserted.rows;
  const extraFarmer = await pool.query(
    `INSERT INTO users (nama, email, password, role) VALUES ('Test Petani Lain', $1, $2, 'petani') RETURNING id`,
    [email('farmer2'), hash]
  );
  const farmer2Id = Number(extraFarmer.rows[0].id);

  const products = await pool.query(
    `INSERT INTO products (farmer_id, category_id, nama_produk, deskripsi, harga, stok, satuan, status, foto_produk)
     VALUES ($1, 1, 'Tomat Test', 'Buah merah segar', 8000, 500, 'kg', 'ready', 'https://example.com/tomat.jpg'),
            ($2, 1, 'Cabai Test', 'Cabai rawit', 9000, 50, 'kg', 'ready', 'https://example.com/cabai.jpg')
     RETURNING id, farmer_id`,
    [farmer.id, farmer2Id]
  );
  const productId = Number(products.rows[0].id);
  const otherProductId = Number(products.rows[1].id);

  const { default: app } = await import('../src/index');
  const server = app.listen(0);
  await new Promise<void>((resolve) => server.once('listening', () => resolve()));
  const port = (server.address() as AddressInfo).port;
  const base = `http://127.0.0.1:${port}`;

  const call = async (token: string | null, method: string, path: string, body?: object) => {
    const response = await fetch(`${base}${path}`, {
      method,
      headers: {
        'Content-Type': 'application/json',
        ...(token ? { Authorization: `Bearer ${token}` } : {}),
      },
      ...(body ? { body: JSON.stringify(body) } : {}),
    });
    const data = await response.json().catch(() => ({}));
    return { status: response.status, body: data as any };
  };

  try {
    const login = async (emailValue: string) => {
      const res = await call(null, 'POST', '/api/auth/login', { email: emailValue, password });
      assert(res.status === 200, `login ${emailValue}`);
      return res.body.token as string;
    };
    const buyerToken = await login(email('buyer'));
    const farmerToken = await login(email('farmer'));
    const buyer2Token = await login(email('buyer2'));

    // ---- CHAT ----
    const room1 = await call(buyerToken, 'POST', '/api/chats', { farmer_id: Number(farmer.id) });
    assert(room1.status === 201, 'pembeli membuat room chat');
    const roomId = room1.body.chat.id;
    const room2 = await call(buyerToken, 'POST', '/api/chats', { farmer_id: Number(farmer.id) });
    assert(room2.status === 201 && room2.body.chat.id === roomId, 'room yang sama tidak dibuat ulang');

    const msg1 = await call(buyerToken, 'POST', `/api/chats/${roomId}/messages`, { message: 'Halo, harga bisa dinegosiasi?' });
    assert(msg1.status === 201 && msg1.body.chat_message.message_type === 'text', 'pembeli mengirim pesan');
    const farmerChats = await call(farmerToken, 'GET', '/api/chats');
    assert(farmerChats.body.chats[0].unread_count === 1, 'unread count petani = 1');
    assert(farmerChats.body.chats[0].partner_id === Number(buyer.id), 'lawan bicara tampil di daftar chat');

    const msg2 = await call(farmerToken, 'POST', `/api/chats/${roomId}/messages`, { message: 'Bisa, silakan ajukan' });
    assert(msg2.status === 201, 'petani membalas pesan');
    await call(farmerToken, 'PATCH', `/api/chats/${roomId}/read`);
    const farmerChats2 = await call(farmerToken, 'GET', '/api/chats');
    assert(farmerChats2.body.chats[0].unread_count === 0, 'read status bekerja');

    const page = await call(buyerToken, 'GET', `/api/chats/${roomId}/messages?limit=1`);
    assert(page.status === 200 && page.body.messages.length === 1 && page.body.has_more === true, 'pagination limit=1 + has_more');
    const firstMessage = page.body.messages[0].id; // message terakhir; gunakan all untuk test after_id
    const all = await call(buyerToken, 'GET', `/api/chats/${roomId}/messages`);
    assert(all.body.messages.length === 2, 'riwayat pesan dapat diambil');
    const later = await call(buyerToken, 'GET', `/api/chats/${roomId}/messages?after_id=${all.body.messages[0].id}&limit=1`);
    assert(later.body.messages.length === 1 && later.body.messages[0].id > all.body.messages[0].id, 'after_id polling pesan baru');
    assert(Number(firstMessage) === later.body.messages[0].id, 'pesan terbaru ada di bawah');
    const older = await call(buyerToken, 'GET', `/api/chats/${roomId}/messages?before_id=${later.body.messages[0].id}&limit=1`);
    assert(older.body.messages.length === 1 && older.body.messages[0].id < later.body.messages[0].id, 'before_id riwayat lama');
    const saved = await pool.query('SELECT COUNT(*)::int AS n FROM chat_messages WHERE room_id = $1', [roomId]);
    assert(saved.rows[0].n === 2, 'pesan tersimpan di PostgreSQL');

    assert((await call(buyer2Token, 'GET', `/api/chats/${roomId}`)).status === 403, 'pembeli lain tidak bisa buka chat');
    assert((await call(buyer2Token, 'POST', `/api/chats/${roomId}/messages`, { message: '/colong' })).status === 403, 'pembeli lain tidak bisa kirim pesan');
    assert((await call(null, 'GET', '/api/chats')).status === 401, 'chat butuh JWT');

    // ---- NEGOSIASI ----
    assert((await call(buyerToken, 'POST', '/api/negotiations', { product_id: productId, price: 0, quantity: 10 })).status === 400, 'harga <= 0 ditolak');
    assert((await call(buyerToken, 'POST', '/api/negotiations', { product_id: productId, price: 6500, quantity: 9999 })).status === 400, 'jumlah > stok ditolak');
    assert((await call(buyerToken, 'POST', '/api/negotiations', { product_id: otherProductId, price: 6500, quantity: 10, farmer_id: farmer.id })).status === 400, 'produk petani lain ditolak');
    assert((await call(farmerToken, 'POST', '/api/negotiations', { product_id: productId, price: 6500, quantity: 10 })).status === 403, 'petani tidak bisa mengajukan negosiasi');

    const created = await call(buyerToken, 'POST', '/api/negotiations', {
      product_id: productId,
      price: 6500,
      quantity: 100,
      message: 'Bisa 6500?',
    });
    assert(created.status === 201 && created.body.negotiation.status === 'pending', 'pembeli mengajukan negosiasi');
    const negId = created.body.negotiation.id;
    const firstOfferId = created.body.negotiation.offers[0].id;
    assert(created.body.negotiation.room_id === roomId, 'negosiasi memakai room chat yang sama');
    assert(created.body.negotiation.card.product_name === 'Tomat Test', 'kartu negosiasi berisi nama produk');

    const chatWithCard = await call(buyerToken, 'GET', `/api/chats/${roomId}/messages?limit=50`);
    const cardMessage = chatWithCard.body.messages.find((m: any) => m.message_type === 'negotiation');
    assert(cardMessage?.negotiation_id === negId && cardMessage?.negotiation_card?.price === 6500, 'pesan negosiasi punya relasi kartu');

    assert((await call(farmerToken, 'GET', '/api/negotiations')).body.negotiations.some((n: any) => n.id === negId), 'petani melihat pengajuan');
    assert((await call(buyer2Token, 'GET', `/api/negotiations/${negId}`)).status === 403, 'IDOR negosiasi ditolak');
    assert((await call(buyerToken, 'PATCH', `/api/negotiations/${negId}/accept`)).status === 400, 'tidak bisa menyetujui penawaran sendiri');

    const counter = await call(farmerToken, 'POST', `/api/negotiations/${negId}/counter`, { price: 7000, quantity: 100 });
    assert(counter.status === 201 && counter.body.negotiation.status === 'pending', 'petani counter offer');
    assert(counter.body.negotiation.offers.length === 2, 'riwayat penawaran tersimpan');
    assert(counter.body.negotiation.offers[0].status === 'superseded', 'penawaran lama jadi superseded');
    assert((await call(farmerToken, 'POST', `/api/negotiations/${negId}/counter`, { price: 7100, quantity: 100 })).status === 400, 'pengaju tidak bisa membalas penawarannya sendiri');

    const accepted = await call(buyerToken, 'PATCH', `/api/negotiations/${negId}/accept`);
    assert(accepted.status === 200 && accepted.body.negotiation.status === 'accepted', 'pembeli menerima counter offer');
    const acceptedId = accepted.body.negotiation.accepted_offer_id;
    assert(acceptedId === counter.body.negotiation.offers[1].id, 'accepted_offer_id menunjuk offer petani');
    assert(accepted.body.negotiation.card.price === 7000, 'harga kesepakatan = 7000, bukan penawaran lama');
    assert((await call(farmerToken, 'PATCH', `/api/negotiations/${negId}/reject`)).status === 400, 'negosiasi accepted tidak bisa diubah');
    assert((await call(buyerToken, 'POST', `/api/negotiations/${negId}/counter`, { price: 6900, quantity: 1 })).status === 400, 'counter ditolak setelah selesai');

    const rejectedFlow = await call(buyerToken, 'POST', '/api/negotiations', { product_id: productId, price: 5000, quantity: 5 });
    const rejectedId = rejectedFlow.body.negotiation.id;
    assert((await call(farmerToken, 'PATCH', `/api/negotiations/${rejectedId}/reject`)).status === 200, 'petani menolak penawaran');
    assert((await call(buyerToken, 'PATCH', `/api/negotiations/${rejectedId}/accept`)).status === 400, 'rejected tidak bisa dilanjutkan');
    const cancelledFlow = await call(buyerToken, 'POST', '/api/negotiations', { product_id: productId, price: 5100, quantity: 5 });
    assert((await call(buyerToken, 'PATCH', `/api/negotiations/${cancelledFlow.body.negotiation.id}/cancel`)).status === 200, 'pembeli membatalkan pengajuan');

    // ---- KERANJANG ----
    const cartAdd = await call(buyerToken, 'POST', `/api/negotiations/${negId}/add-to-cart`);
    assert(cartAdd.status === 201 && Number(cartAdd.body.cart_item.harga_satuan) === 7000, 'harga kesepakatan masuk cart snapshot');
    assert(Number(cartAdd.body.cart_item.jumlah) === 100, 'jumlah kesepakatan dipertahankan');
    assert((await call(buyerToken, 'POST', `/api/negotiations/${negId}/add-to-cart`)).status === 400, 'kesepakatan tidak masuk dua kali');

    assert((await call(buyerToken, 'POST', '/api/cart/items', { product_id: productId, jumlah: 2 })).status === 200, 'cart biasa tetap berfungsi');
    const cart = await call(buyerToken, 'GET', '/api/cart');
    assert(cart.body.cart.items.length === 2, 'item negosiasi & biasa jadi baris terpisah');
    assert(cart.body.cart.total === 716000, `total cart = 716000 (dapat ${cart.body.cart.total})`);
    const negItem = cart.body.cart.items.find((i: any) => i.negotiation_id === negId);
    assert((await call(buyerToken, 'PUT', `/api/cart/items/${negItem.id}`, { jumlah: 1 })).status === 400, 'qty item negosiasi tidak bisa diubah');

    // ---- CHECKOUT ----
    const order = await call(buyerToken, 'POST', '/api/orders', { alamat_pengiriman: 'Jl. Merdeka No. 1, Desa Sukamaju' });
    assert(order.status === 201 && order.body.orders.length === 1, 'checkout dibuat');
    assert(Number(order.body.orders[0].total_harga) === 716000, 'total order pakai harga efektif');
    const orderItems = await pool.query('SELECT harga_satuan, subtotal FROM order_items WHERE order_id = $1 ORDER BY harga_satuan', [order.body.orders[0].id]);
    assert(orderItems.rows.length === 2 && Number(orderItems.rows[0].harga_satuan) === 7000, 'order_items menyimpan harga negosiasi');
    const stock = await pool.query('SELECT stok FROM products WHERE id = $1', [productId]);
    assert(Number(stock.rows[0].stok) === 398, 'stok berkurang 102');
    const emptyCart = await call(buyerToken, 'GET', '/api/cart');
    assert(emptyCart.body.cart.items.length === 0, 'cart kosong setelah checkout');
    assert((await call(buyerToken, 'POST', '/api/orders', { alamat_pengiriman: 'Jl. Merdeka No. 1' })).status === 400, 'checkout ulang ditolak');

    // Checkout gagal harus rollback
    assert((await call(buyerToken, 'POST', '/api/cart/items', { product_id: productId, jumlah: 1 })).status === 200, 'tambah 1 item untuk uji rollback');
    await pool.query("UPDATE products SET stok = 0, status = 'sold_out' WHERE id = $1", [productId]);
    const beforeOrders = await pool.query('SELECT COUNT(*)::int AS n FROM orders');
    const failed = await call(buyerToken, 'POST', '/api/orders', { alamat_pengiriman: 'Jl. Merdeka No. 1' });
    assert(failed.status === 400, 'checkout produk sold_out ditolak');
    const afterOrders = await pool.query('SELECT COUNT(*)::int AS n FROM orders');
    assert(afterOrders.rows[0].n === beforeOrders.rows[0].n, 'checkout gagal tidak membuat order');
    const stillInCart = await call(buyerToken, 'GET', '/api/cart');
    assert(stillInCart.body.cart.items.length === 1, 'cart tidak berubah saat checkout gagal');

    console.log('\nSEMUA TEST LULUS');
  } finally {
    server.close();
    const ids = [buyer.id, farmer.id, buyer2.id, farmer2Id];
    await pool.query('DELETE FROM order_items WHERE order_id IN (SELECT id FROM orders WHERE buyer_id = ANY($1::bigint[]))', [ids]);
    await pool.query('DELETE FROM orders WHERE buyer_id = ANY($1::bigint[])', [ids]);
    await pool.query('DELETE FROM users WHERE id = ANY($1::bigint[])', [ids]);
    await pool.end();
  }
};

run().catch((error) => {
  console.error(error.message);
  process.exit(1);
});
