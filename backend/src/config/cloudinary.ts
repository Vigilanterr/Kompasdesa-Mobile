import { v2 as cloudinary } from 'cloudinary';

const cloudinaryUrl = process.env.CLOUDINARY_URL;

let cloudName = process.env.CLOUDINARY_CLOUD_NAME;
let apiKey = process.env.CLOUDINARY_API_KEY;
let apiSecret = process.env.CLOUDINARY_API_SECRET;

if (cloudinaryUrl) {
  try {
    const parsed = new URL(cloudinaryUrl);
    cloudName = parsed.hostname;
    apiKey = decodeURIComponent(parsed.username);
    apiSecret = decodeURIComponent(parsed.password);
  } catch (error) {
    console.error('CLOUDINARY_URL tidak valid:', (error as Error).message);
  }
}

if (!cloudName || !apiKey || !apiSecret) {
  console.error('Konfigurasi Cloudinary belum lengkap. Set CLOUDINARY_URL atau CLOUDINARY_CLOUD_NAME/API_KEY/API_SECRET.');
}

cloudinary.config({
  cloud_name: cloudName,
  api_key: apiKey,
  api_secret: apiSecret,
  secure: true,
});

export const uploadImage = (base64Data: string, folder: string = 'kompasdesa'): Promise<string> => {
  const data = base64Data.startsWith('data:image')
    ? base64Data
    : `data:image/jpeg;base64,${base64Data}`;
  return new Promise((resolve, reject) => {
    cloudinary.uploader.upload(
      data,
      { folder, resource_type: 'image' },
      (error, result) => {
        if (error) reject(error);
        else resolve(result?.secure_url || '');
      }
    );
  });
};

export const deleteImage = (publicId: string): Promise<void> => {
  return new Promise((resolve, reject) => {
    cloudinary.uploader.destroy(publicId, (error) => {
      if (error) reject(error);
      else resolve();
    });
  });
};

export default cloudinary;