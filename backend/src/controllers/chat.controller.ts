import { Response } from 'express';
import pool from '../config/db';
import { AuthRequest } from '../middleware/auth.middleware';
import {
  createChatSchema,
  roomIdSchema,
  sendMessageSchema,
  messageQuerySchema,
} from '../validations/chat.validations';
import { getOrCreateRoom, roomForUser } from '../services/chat.service';
import { negotiationCard } from '../services/negotiation.service';
import { notify } from '../services/notification.service';

const withCards = async (rows: any[]) => {
  const cards = new Map<number, any>();
  for (const row of rows) {
    const id = Number(row.negotiation_id);
    if (id && !cards.has(id)) cards.set(id, await negotiationCard(id));
  }
  return rows.map((row) => ({
    ...row,
    id: Number(row.id),
    room_id: Number(row.room_id),
    sender_id: Number(row.sender_id),
    negotiation_id: row.negotiation_id ? Number(row.negotiation_id) : null,
    unread_count: row.unread_count !== undefined ? Number(row.unread_count) : undefined,
    negotiation_card: cards.get(Number(row.negotiation_id)) ?? null,
  }));
};

export const getChats = async (req: AuthRequest, res: Response) => {
  const userId = req.user!.id;
  try {
    const result = await pool.query(
      `SELECT r.*, b.nama AS buyer_nama, f.nama AS farmer_nama,
              (SELECT m.message FROM chat_messages m WHERE m.room_id = r.id ORDER BY m.id DESC LIMIT 1) AS last_message,
              (SELECT m.message_type FROM chat_messages m WHERE m.room_id = r.id ORDER BY m.id DESC LIMIT 1) AS last_message_type,
              (SELECT m.created_at FROM chat_messages m WHERE m.room_id = r.id ORDER BY m.id DESC LIMIT 1) AS last_message_at,
              (SELECT m.negotiation_id FROM chat_messages m WHERE m.room_id = r.id ORDER BY m.id DESC LIMIT 1) AS negotiation_id,
              (SELECT COUNT(*)::int FROM chat_messages m
                WHERE m.room_id = r.id AND m.sender_id <> $1 AND m.is_read = FALSE) AS unread_count
       FROM chat_rooms r
       JOIN users b ON b.id = r.buyer_id
       JOIN users f ON f.id = r.farmer_id
       WHERE r.buyer_id = $1 OR r.farmer_id = $1
       ORDER BY r.last_message_at DESC`,
      [userId]
    );

    const chats = await Promise.all(
      result.rows.map(async (room: any) => {
        const isBuyer = Number(room.buyer_id) === Number(userId);
        const card = room.negotiation_id ? await negotiationCard(Number(room.negotiation_id)) : null;
        return {
          ...room,
          id: Number(room.id),
          buyer_id: Number(room.buyer_id),
          farmer_id: Number(room.farmer_id),
          unread_count: Number(room.unread_count),
          partner_id: isBuyer ? Number(room.farmer_id) : Number(room.buyer_id),
          partner_nama: isBuyer ? room.farmer_nama : room.buyer_nama,
          last_message_card: card,
        };
      })
    );
    res.status(200).json({ chats });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const createChat = async (req: AuthRequest, res: Response) => {
  const parsed = createChatSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  const user = req.user!;
  const isBuyer = user.role === 'pembeli';
  const targetId = isBuyer ? parsed.data.farmer_id : parsed.data.buyer_id;
  if (!targetId) {
    res.status(403).json({ error: 'Akses ditolak: petani/buyer diperlukan' });
    return;
  }
  if (isBuyer && user.role !== 'pembeli') {
    res.status(403).json({ error: 'Akses ditolak: khusus pembeli' });
    return;
  }
  if (!isBuyer && user.role !== 'petani') {
    res.status(403).json({ error: 'Akses ditolak: khusus petani' });
    return;
  }

  try {
    const target = await pool.query('SELECT id, role FROM users WHERE id = $1', [targetId]);
    if (target.rows.length === 0) {
      res.status(404).json({ error: 'User tujuan tidak ditemukan' });
      return;
    }
    const expectedRole = isBuyer ? 'petani' : 'pembeli';
    if (target.rows[0].role !== expectedRole) {
      res.status(400).json({ error: `User tujuan harus berrole ${expectedRole}` });
      return;
    }

    const room = await getOrCreateRoom(pool, isBuyer ? user.id : targetId, isBuyer ? targetId : user.id);
    res.status(201).json({ message: 'Percakapan siap digunakan', chat: { ...room, id: Number(room.id) } });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getChatById = async (req: AuthRequest, res: Response) => {
  const parsed = roomIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  try {
    const room = await roomForUser(parsed.data.roomId, req.user!.id);
    if (!room) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }
    res.status(200).json({ chat: { ...room, id: Number(room.id) } });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const getMessages = async (req: AuthRequest, res: Response) => {
  const roomParsed = roomIdSchema.safeParse(req.params);
  const queryParsed = messageQuerySchema.safeParse(req.query);
  if (!roomParsed.success || !queryParsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  try {
    const room = await roomForUser(roomParsed.data.roomId, req.user!.id);
    if (!room) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }

    const { before_id, after_id } = queryParsed.data;
    const limit = queryParsed.data.limit ?? 50;
    const conditions = ['m.room_id = $1'];
    const params: (number | string)[] = [roomParsed.data.roomId];
    if (before_id) {
      params.push(before_id);
      conditions.push(`m.id < $${params.length}`);
    }
    if (after_id) {
      params.push(after_id);
      conditions.push(`m.id > $${params.length}`);
    }
    params.push(limit);

    const descending = Boolean(before_id) || !after_id;
    const result = await pool.query(
      `SELECT m.*, u.nama AS sender_nama
       FROM chat_messages m
       JOIN users u ON u.id = m.sender_id
       WHERE ${conditions.join(' AND ')}
       ORDER BY m.id ${descending ? 'DESC' : 'ASC'}
       LIMIT $${params.length}`,
      params
    );
    const rows = descending ? result.rows.reverse() : result.rows;
    res.status(200).json({
      messages: await withCards(rows),
      has_more: result.rows.length === limit,
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const sendMessage = async (req: AuthRequest, res: Response) => {
  const roomParsed = roomIdSchema.safeParse(req.params);
  const bodyParsed = sendMessageSchema.safeParse(req.body);
  if (!roomParsed.success || !bodyParsed.success) {
    res.status(400).json({ error: 'Input tidak valid' });
    return;
  }

  try {
    const room = await roomForUser(roomParsed.data.roomId, req.user!.id);
    if (!room) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }

    const result = await pool.query(
      `INSERT INTO chat_messages (room_id, sender_id, message, message_type)
       VALUES ($1, $2, $3, 'text') RETURNING *`,
      [room.id, req.user!.id, bodyParsed.data.message]
    );
    await pool.query('UPDATE chat_rooms SET last_message_at = NOW(), updated_at = NOW() WHERE id = $1', [room.id]);
    const recipientId = Number(room.buyer_id) === Number(req.user!.id)
      ? Number(room.farmer_id)
      : Number(room.buyer_id);
    const preview = bodyParsed.data.message.length > 80
      ? `${bodyParsed.data.message.substring(0, 80)}...`
      : bodyParsed.data.message;
    await notify(recipientId, 'chat', 'Pesan baru', preview, { room_id: Number(room.id) });

    res.status(201).json({ message: 'Pesan terkirim', chat_message: { ...result.rows[0], id: Number(result.rows[0].id) } });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};

export const markAsRead = async (req: AuthRequest, res: Response) => {
  const parsed = roomIdSchema.safeParse(req.params);
  if (!parsed.success) {
    res.status(400).json({ error: 'ID tidak valid' });
    return;
  }

  try {
    const room = await roomForUser(parsed.data.roomId, req.user!.id);
    if (!room) {
      res.status(403).json({ error: 'Akses ditolak' });
      return;
    }

    await pool.query(
      'UPDATE chat_messages SET is_read = TRUE WHERE room_id = $1 AND sender_id <> $2 AND is_read = FALSE',
      [room.id, req.user!.id]
    );
    res.status(200).json({ message: 'Pesan ditandai sudah dibaca' });
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: 'Terjadi kesalahan pada server' });
  }
};
