import { z } from 'zod';

export const paymentIdSchema = z.object({
    id: z.coerce.number().int().positive(),
});
