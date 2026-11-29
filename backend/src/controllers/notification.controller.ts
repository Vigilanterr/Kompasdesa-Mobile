import pool from '../config/db';
import { Response } from 'express';
import { AuthRequest } from '../middleware/auth.middleware';

export const getNotifications = async (req: AuthRequest, res: Response) => {
  const userId = req.user!.id;
  const limitRaw = Number(req.query.limit);
  const limit = Number.isInteger(limitRaw) && limitRaw > 0 ? Math.min(limitRaw, 100) : 50;
  const type = req.query.type?.toString();
  const unreadOnly = req.query.unread === '1' || req.query.unread === 'true';

  try {
    const params: any[] = [userId];
    let where = 'user_id = $1';
    if (type) {
      params.push(type);
      where += ` AND type = $${params.length}`;
    }
    if (unreadOnly) where += ' AND is_read = FALSE';
    params.push(limit);
    const result = await pool.query(
      `SELECT id, type, title, body, data, is_read, created_at
       FROM notifications WHERE ${where}
       ORDER BY created_at DESC LIMIT $${params.length}`,
      params,
    );
    res.status(200).json({ notifications: result.rows });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getUnreadCount = async (req: AuthRequest, res: Response) => {
  try {
    const result = await pool.query(
      'SELECT COUNT(*)::int AS count FROM notifications WHERE user_id = $1 AND is_read = FALSE',
      [req.user!.id],
    );
    res.status(200).json({ unread: result.rows[0].count });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const markNotificationRead = async (req: AuthRequest, res: Response) => {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }
  try {
    await pool.query('UPDATE notifications SET is_read = TRUE WHERE id = $1 AND user_id = $2', [id, req.user!.id]);
    res.status(200).json({ message: 'Notifikasi ditandai sudah dibaca' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const markAllNotificationsRead = async (req: AuthRequest, res: Response) => {
  try {
    await pool.query('UPDATE notifications SET is_read = TRUE WHERE user_id = $1 AND is_read = FALSE', [req.user!.id]);
    res.status(200).json({ message: 'Semua notifikasi ditandai sudah dibaca' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};
