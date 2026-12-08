import { z } from 'zod';

export const createOrderSchema = z.object({
  // Alamat kini opsional: checkout tidak lagi mewajibkan data alamat pembeli.
  alamat_pengiriman: z.string().min(5).optional(),
  item_ids: z.array(z.coerce.number().int().positive()).optional(),
  shipping: z
    .array(
      z.object({
        farmer_id: z.coerce.number().int().positive(),
        method: z.enum(['pickup', 'expedition']).default('pickup'),
        destination_city_id: z.coerce.number().int().positive().optional(),
        courier: z.string().min(2).max(20).optional(),
        service: z.string().min(1).max(50).optional(),
      })
    )
    .optional(),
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
