import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/app_helpers.dart';
import '../../../core/app_theme.dart';
import '../../../widgets/farmer/farmer_menu_button.dart';

class FarmerGuideScreen extends StatelessWidget {
  final bool showHelp;
  const FarmerGuideScreen({super.key, this.showHelp = false});

  static const _guides = [
    (
      'Menambah komoditas',
      Icons.add_box_outlined,
      'Buka menu Komoditas lalu tekan Tambah. Isi foto, kategori, nama, harga, stok, satuan, dan berat. Atur harga minimum/maksimum bila ingin menerima nego. Simpan untuk menampilkan komoditas di toko.',
    ),
    (
      'Mengelola stok',
      Icons.warehouse_outlined,
      'Menu Stok menampilkan seluruh komoditas. Tekan ikon pensil untuk memperbarui jumlah. Stok 10 atau kurang ditandai menipis; stok 0 otomatis berstatus habis.',
    ),
    (
      'Memproses pesanan',
      Icons.receipt_long_outlined,
      'Pesanan masuk berstatus menunggu. Konfirmasi, proses, lalu kirim. Setelah pembeli menerima, tandai selesai agar pendapatan dan ulasan tercatat.',
    ),
    (
      'Negosiasi harga',
      Icons.handshake_outlined,
      'Pembeli dapat menawar melalui chat. Anda bisa menerima, menolak, atau memberi penawaran balik. Penawaran yang disetujui dapat langsung dimasukkan ke keranjang pembeli.',
    ),
    (
      'Kalender & catatan panen',
      Icons.event_note_outlined,
      'Jadwalkan panen pada menu Panen agar pembeli tahu ketersediaan. Gunakan Catatan Panen untuk mencatat perawatan, hasil panen, penjualan, atau biaya.',
    ),
    (
      'Target & pencapaian',
      Icons.flag_outlined,
      'Tetapkan target penjualan bulanan, triwulan, atau tahunan. Pencapaian dihitung otomatis dari pesanan selesai. Raih badge untuk memantau perkembangan toko.',
    ),
    (
      'Membaca analitik',
      Icons.insights_outlined,
      'Analitik menampilkan pendapatan, rata-rata pesanan, kategori teratas, status pesanan, pembeli, dan produk terlaris. Gunakan untuk menentukan komoditas yang perlu ditingkatkan.',
    ),
  ];

  static const _faqs = [
    (
      'Mengapa komoditas saya tidak muncul?',
      'Pastikan status komoditas Tersedia dan stok lebih dari 0. Komoditas dengan stok habis tidak dapat dipesan.',
    ),
    (
      'Bagaimana cara mengubah harga?',
      'Buka Komoditas, pilih Kelola pada komoditas terkait, ubah harga, lalu simpan. Riwayat harga transaksi lama tidak berubah.',
    ),
    (
      'Kapan pendapatan dihitung?',
      'Pendapatan dihitung dari total pesanan berstatus selesai. Pesanan yang dibatalkan tidak dihitung.',
    ),
    (
      'Mengapa saya tidak bisa menandai selesai?',
      'Pastikan pesanan sudah dikirim dan pembeli mengonfirmasi penerimaan. Status harus mengikuti alur pesanan.',
    ),
    (
      'Apakah data saya aman?',
      'Semua permintaan memakai sesi login Anda. Server memverifikasi kepemilikan data sebelum mengubah atau menghapus.',
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const FarmerMenuButton(),
      title: Text(showHelp ? 'Bantuan' : 'Panduan Petani'),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppTheme.primaryDark, AppTheme.primary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: AppTheme.cardRadius,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                showHelp ? Icons.support_agent : Icons.menu_book_outlined,
                color: AppTheme.gold,
                size: 30,
              ),
              const SizedBox(height: 10),
              Text(
                showHelp ? 'Butuh bantuan?' : 'Panduan penggunaan',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                showHelp
                    ? 'Temukan jawaban cepat atau hubungi tim dukungan KompasDesa.'
                    : 'Pelajari alur mengelola toko dan panen langsung dari aplikasi.',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!showHelp) ...[
          ..._guides.map(
            (item) => _GuideTile(
              title: item.$1,
              icon: item.$2,
              body: item.$3,
            ),
          ),
        ] else ...[
          const Text(
            'Pertanyaan umum',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          ..._faqs.map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppTheme.cardRadius,
                border: Border.all(color: AppTheme.border),
              ),
              child: ExpansionTile(
                shape: const Border(),
                leading: const Icon(
                  Icons.help_outline,
                  color: AppTheme.primary,
                  size: 20,
                ),
                title: Text(
                  item.$1,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      item.$2,
                      style: const TextStyle(
                        fontSize: 12,
                        height: 1.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: AppTheme.cardRadius,
              border: Border.all(color: AppTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Hubungi dukungan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Tim KompasDesa siap membantu kendala akun, pesanan, dan pembayaran.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                _contact(
                  context,
                  'Email',
                  'halo@kompasdesa.site',
                  Icons.email_outlined,
                ),
                const SizedBox(height: 8),
                _contact(
                  context,
                  'WhatsApp',
                  '+62 812 0000 0000',
                  Icons.chat_outlined,
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  Widget _contact(
    BuildContext context,
    String label,
    String value,
    IconData icon,
  ) => InkWell(
    borderRadius: AppTheme.radius,
    onTap: () async {
      await Clipboard.setData(ClipboardData(text: value));
      if (context.mounted) {
        showMessage(context, '$label disalin: $value');
      }
    },
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.primarySoft,
        borderRadius: AppTheme.radius,
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppTheme.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.copy_outlined,
            size: 16,
            color: AppTheme.textSecondary,
          ),
        ],
      ),
    ),
  );
}

class _GuideTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final String body;

  const _GuideTile({
    required this.title,
    required this.icon,
    required this.body,
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: AppTheme.cardRadius,
      border: Border.all(color: AppTheme.border),
    ),
    child: ExpansionTile(
      shape: const Border(),
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: AppTheme.primarySoft,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, size: 18, color: AppTheme.primary),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            body,
            style: const TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
