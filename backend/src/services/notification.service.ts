import pool from '../config/db';

export type NotificationType =
  | 'order'
  | 'payment'
  | 'review'
  | 'chat'
  | 'negotiation'
  | 'harvest'
  | 'system';

export const notify = async (
  userId: number | string,
  type: NotificationType,
  title: string,
  body: string,
  data: Record<string, unknown> = {},
): Promise<void> => {
  try {
    await pool.query(
      `INSERT INTO notifications (user_id, type, title, body, data)
       VALUES ($1, $2, $3, $4, $5::jsonb)`,
      [userId, type, title, body, JSON.stringify(data)],
    );
  } catch (error) {
    // Notifikasi tidak boleh menggagalkan transaksi utama saat tabel belum termigrasi.
    console.warn('Gagal membuat notifikasi:', (error as Error).message);
  }
};
