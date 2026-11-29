import { Response } from 'express';
import { AuthRequest } from '../middleware/auth.middleware';
import { uploadImage } from '../config/cloudinary';

const ALLOWED_FOLDERS = new Set(['products', 'users', 'reviews', 'general']);

export const uploadGenericPhoto = async (req: AuthRequest, res: Response) => {
  const { image, folder } = req.body as any;
  if (!image || typeof image !== 'string' || !image.startsWith('data:image')) {
    res.status(400).json({ error: 'Foto dalam format base64 wajib diunggah' });
    return;
  }

  const name = String(folder ?? 'general');
  const target = ALLOWED_FOLDERS.has(name) ? name : 'general';
  try {
    const imageUrl = await uploadImage(image, `kompasdesa/${target}`);
    res.status(200).json({ message: 'Foto berhasil diupload', imageUrl });
  } catch (error) {
    console.error(error);
    const message = (error as any)?.message ?? 'Gagal mengupload foto';
    res.status(502).json({ error: 'Cloudinary: ' + message });
  }
};
