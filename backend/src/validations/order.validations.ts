import { z } from 'zod';

export const createOrderSchema = z.object({
  // Alamat kini opsional: checkout tidak lagi mewajibkan data alamat pembeli.
  alamat_pengiriman: z.string().min(5).optional(),
  item_ids: z.array(z.coerce.number().int().positive()).optional(),
});

export const updateOrderStatusSchema = z.object({
  status: z.enum([
    'pending',
    'confirmed',
    'processing',
    'shipped',
    'completed',
    'cancelled',
  ]),
});

export const orderIdSchema = z.object({
  id: z.coerce.number().int().positive(),
});
