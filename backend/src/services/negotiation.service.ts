import pool from '../config/db';

export const negotiationCard = async (negotiationId: number) => {
  const result = await pool.query(
    `SELECT n.id AS negotiation_id, p.nama_produk AS product_name,
            o.price, o.quantity, p.satuan AS unit,
            (o.price * o.quantity)::numeric(12,2) AS total,
            n.status, o.offered_by, o.status AS offer_status
     FROM negotiations n
     JOIN products p ON p.id = n.product_id
     LEFT JOIN negotiation_offers o ON o.id = COALESCE(n.accepted_offer_id, n.current_offer_id)
     WHERE n.id = $1`,
    [negotiationId]
  );
  const row = result.rows[0];
  if (!row) return null;
  return {
    type: 'negotiation',
    negotiation_id: Number(row.negotiation_id),
    product_name: row.product_name,
    price: Number(row.price),
    quantity: Number(row.quantity),
    unit: row.unit,
    total: Number(row.total),
    status: row.status,
    offered_by: Number(row.offered_by),
    offer_status: row.offer_status,
  };
};
