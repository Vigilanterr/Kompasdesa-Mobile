<div align="center">
  <img src="mobile/assets/images/logo_warna.png" alt="KompasDesa" width="180" />

  # KompasDesa

  **Marketplace pertanian yang menghubungkan petani langsung dengan pembeli.**

  Aplikasi mobile Flutter dengan REST API Node.js/Express dan database PostgreSQL.

  ![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)
  ![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)
  ![Node.js](https://img.shields.io/badge/Node.js-20%2B-339933?logo=node.js&logoColor=white)
  ![Express](https://img.shields.io/badge/Express-5-000000?logo=express&logoColor=white)
  ![TypeScript](https://img.shields.io/badge/TypeScript-6.x-3178C6?logo=typescript&logoColor=white)
  ![PostgreSQL](https://img.shields.io/badge/PostgreSQL-14%2B-4169E1?logo=postgresql&logoColor=white)

</div>

---

## Tentang Proyek

KompasDesa adalah platform jual-beli hasil pertanian yang mempertemukan petani dan pembeli secara langsung. Petani dapat memasarkan produk tanpa perantara, sementara pembeli mendapatkan akses ke produk segar dari sumbernya.

Aplikasi ini mendukung dua peran utama:

| Peran | Deskripsi |
|---|---|
| Petani | Mengelola profil usaha, produk, kategori, harga, stok, panen, pesanan masuk, serta memantau performa penjualan. |
| Pembeli | Menjelajahi katalog, mencari produk/petani, mengelola keranjang, checkout, melakukan pembayaran, melacak pesanan, chat, dan negosiasi. |

## Fitur Utama

### Pembeli
- Autentikasi dan sesi pengguna (Clerk + token sesi aplikasi).
- Beranda dengan eksplorasi produk, kategori, dan petani.
- Pencarian produk/petani serta halaman detail produk.
- Keranjang belanja (tambah, ubah jumlah, hapus item).
- Checkout dengan pilihan alamat dan opsi pengiriman/ambil sendiri.
- Integrasi pembayaran Midtrans Snap (in-app WebView).
- Riwayat pesanan, detail pesanan, pembatalan, dan konfirmasi status.
- Chat dengan petani dan negosiasi harga dari chat.
- Ulasan produk/pesanan.
- Notifikasi dan manajemen profil/alamat.

### Petani
- Dashboard ringkasan usaha.
- Manajemen produk (CRUD, foto, stok, satuan, status).
- Manajemen kategori.
- Manajemen pesanan masuk dan pembaruan status.
- Jadwal panen, catatan, target, riwayat harga, dan analitik penjualan.
- Profil petani, ulasan, dan data pembeli terkait transaksi.

### Sistem
- REST API modular (route, controller, middleware, validation).
- Validasi input dengan Zod.
- Otorisasi berbasis peran (`pembeli` / `petani`).
- Upload media melalui Cloudinary.
- Dokumentasi API dengan Swagger UI.
- Migrasi database SQL berurutan.

## Teknologi

| Layer | Teknologi |
|---|---|
| Mobile | Flutter (Material 3), Dart, Clerk Flutter, `http`, `shared_preferences`, `webview_flutter` |
| Backend | Node.js, Express 5, TypeScript, `tsx`, `nodemon` |
| Database | PostgreSQL (`pg`) |
| Auth & Security | Clerk, JWT (`jsonwebtoken`), `bcrypt` |
| Validasi | Zod |
| Media | Cloudinary |
| Dokumentasi API | Swagger (`swagger-jsdoc`, `swagger-ui-express`) |

## Arsitektur

```text
Flutter Mobile App
  (screens, widgets, services/api.dart, Clerk auth)
            |
            | HTTPS / JSON (Bearer token)
            v
Express REST API (TypeScript)
  (routes -> middleware -> controllers -> validations/services)
            |
            v
PostgreSQL
```

Catatan arus backend: request masuk ke route, diverifikasi oleh middleware autentikasi/otorisasi, divalidasi, lalu diproses controller dan mengakses database.

## Struktur Proyek

```text
.
├── backend/                  # REST API
│   ├── migrations/           # SQL migration files (001-020+)
│   └── src/
│       ├── config/           # Database, Swagger, Cloudinary
│       ├── controllers/      # Business logic per resource
│       ├── middleware/       # Auth, role guard, error handler
│       ├── routes/           # Endpoint definitions
│       ├── services/         # Integrasi layanan pendukung
│       ├── utils/            # Helper/utilities
│       ├── validations/      # Zod schemas
│       └── index.ts          # Server entry point
│
├── mobile/                   # Flutter application
│   ├── assets/
│   │   ├── animations/
│   │   └── images/           # Logo dan aset gambar
│   └── lib/
│       ├── core/             # Theme, locale, helpers
│       ├── l10n/             # Localization
│       ├── screens/          # auth, user, farmer, shared
│       ├── services/         # API client (api.dart)
│       ├── widgets/          # Reusable UI components
│       └── main.dart         # App entry point
│
└── README.md
```

## Memulai

### Prasyarat

- [Node.js](https://nodejs.org/) v20.6+ (script dev backend menggunakan `--env-file`)
- [PostgreSQL](https://www.postgresql.org/) v14+
- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.x (Dart SDK `^3.13`)
- Emulator Android/iOS atau perangkat fisik

### 1. Clone Repository

```bash
git clone <url-repository>
cd <nama-folder>
```

### 2. Setup Backend

```bash
cd backend
npm install
```

Buat file `.env` di folder `backend/`:

```env
PORT=5000
DATABASE_URL=postgresql://USER:PASSWORD@HOST:5432/kompasdesa
JWT_SECRET=your_jwt_secret

# Cloudinary (upload media)
CLOUDINARY_URL=cloudinary://API_KEY:API_SECRET@CLOUD_NAME
# atau:
# CLOUDINARY_CLOUD_NAME=
# CLOUDINARY_API_KEY=
# CLOUDINARY_API_SECRET=

# Opsional (sesuai integrasi aktif)
# API_URL=https://your-api-domain.com
# MIDTRANS_SERVER_KEY=
# MIDTRANS_CLIENT_KEY=
```

Siapkan database dan jalankan migrasi:

```bash
createdb kompasdesa
npm run migrate
```

Jalankan server development:

```bash
npm run dev
```

Server default: `http://localhost:5000`  
Swagger UI: `http://localhost:5000/api-docs`

### 3. Setup Mobile

```bash
cd mobile
flutter pub get
```

Atur base URL API di `mobile/lib/services/api.dart`:

```dart
static const String baseUrl = 'http://localhost:5000/api';
```

Panduan URL lokal:

| Target | Base URL |
|---|---|
| Android Emulator | `http://10.0.2.2:5000/api` |
| iOS Simulator | `http://localhost:5000/api` |
| Perangkat fisik | `http://<IP-KOMPUTER-ANDA>:5000/api` |

Jalankan aplikasi:

```bash
# Opsional: isi jika memakai Clerk
flutter run --dart-define=CLERK_PUBLISHABLE_KEY=your_clerk_publishable_key
```

## API

Dokumentasi endpoint tersedia melalui Swagger UI saat backend berjalan:

- Local: `http://localhost:5000/api-docs`

Cakupan modul API meliputi: auth, users, products, categories, cart, orders, payments, shipping, chat, negotiations, reviews, notifications, harvest, dashboard, dan upload.

## Database

Migrasi disimpan di `backend/migrations/` dan dijalankan berurutan menggunakan script migrasi proyek.

```bash
cd backend
npm run migrate
```

Pastikan `DATABASE_URL` mengarah ke database yang benar sebelum menjalankan migrasi.

## Catatan Pengembangan

- `mobile/lib/services/api.dart` adalah titik pusat integrasi API mobile.
- Jangan menyimpan secret (API key/token) di repository.
- Untuk perubahan skema, tambahkan file migrasi baru; hindari mengubah migrasi yang sudah dipakai bersama.
- Detail panduan kerja mobile/redesign buyer tersedia di `mobile/AGENTS.md`.

## Lisensi

Proyek ini dikembangkan untuk kebutuhan pembelajaran/internal. Tambahkan lisensi resmi jika proyek akan dipublikasikan atau didistribusikan.
