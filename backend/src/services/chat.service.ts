import { Pool, PoolClient } from 'pg';
import pool from '../config/db';

type Queryable = Pool | PoolClient;

export const getOrCreateRoom = async (db: Queryable, buyerId: number, farmerId: number) => {
  const result = await db.query(
    `INSERT INTO chat_rooms (buyer_id, farmer_id) VALUES ($1, $2)
     ON CONFLICT (buyer_id, farmer_id) DO UPDATE SET updated_at = NOW()
     RETURNING *`,
    [buyerId, farmerId]
  );
  return result.rows[0];
};

export const roomForUser = async (roomId: number, userId: number) => {
  const result = await pool.query(
    `SELECT r.*, b.nama AS buyer_nama, f.nama AS farmer_nama
     FROM chat_rooms r
     JOIN users b ON b.id = r.buyer_id
     JOIN users f ON f.id = r.farmer_id
     WHERE r.id = $1 AND (r.buyer_id = $2 OR r.farmer_id = $2)`,
    [roomId, userId]
  );
  return result.rows[0] ?? null;
};
