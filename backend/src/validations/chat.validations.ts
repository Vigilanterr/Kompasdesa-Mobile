import { z } from 'zod';

export const createChatSchema = z
  .object({
    farmer_id: z.coerce.number().int().positive().optional(),
    buyer_id: z.coerce.number().int().positive().optional(),
  })

export const roomIdSchema = z.object({
  roomId: z.coerce.number().int().positive(),
});

export const sendMessageSchema = z.object({
  message: z.string().trim().min(1).max(2000),
});

export const messageQuerySchema = z.object({
  before_id: z.coerce.number().int().positive().optional(),
  after_id: z.coerce.number().int().positive().optional(),
  limit: z.coerce.number().int().positive().max(50).optional(),
});
