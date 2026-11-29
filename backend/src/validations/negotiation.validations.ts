import { z } from 'zod';

export const negotiationIdSchema = z.object({
  id: z.coerce.number().int().positive(),
});

export const createNegotiationSchema = z.object({
  product_id: z.coerce.number().int().positive(),
  farmer_id: z.coerce.number().int().positive().optional(),
  price: z.coerce.number().positive(),
  quantity: z.coerce.number().positive(),
  message: z.string().trim().max(500).optional(),
});

export const counterNegotiationSchema = z.object({
  price: z.coerce.number().positive(),
  quantity: z.coerce.number().positive(),
  message: z.string().trim().max(500).optional(),
});
