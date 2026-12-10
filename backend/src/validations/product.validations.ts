import { z } from 'zod';

export const productSchema = z.object({
  category_id: z.coerce.number().int().positive(),
  nama_produk: z.string().min(1).max(150),
  deskripsi: z.string().min(1),
  harga: z.coerce.number().positive(),
  stok: z.coerce.number().int().nonnegative(),
  berat_gram: z.coerce.number().int().nonnegative().optional(),
  satuan: z.string().min(1).max(30),
  foto_produk: z.string().min(1),
  foto_tambahan: z.array(z.string().min(1)).max(2).optional(),
  status: z.enum(['ready', 'sold_out']).optional(),
  min_price: z.coerce.number().positive().optional(),
  max_price: z.coerce.number().positive().optional(),
  fixed_price: z.coerce.number().positive().optional(),
  min_weight_for_nego: z.coerce.number().positive().optional(),
  quality: z.string().max(30).optional(),
  is_published: z.boolean().optional(),
  lokasi: z.string().max(255).optional(),
});

export const productIdSchema = z.object({
  id: z.coerce.number().int().positive(),
});
