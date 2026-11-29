import { v2 as cloudinary } from 'cloudinary';

const cloudinaryUrl = process.env.CLOUDINARY_URL;

let cloudName = process.env.CLOUDINARY_CLOUD_NAME || 'jtrzdjst';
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

const hasSignedCredentials = Boolean(cloudName && apiKey && apiSecret);
const uploadPresetName = 'kompasdesa_mobile';

if (!hasSignedCredentials) {
  console.error('Konfigurasi Cloudinary tidak lengkap; memakai upload unsigned preset', uploadPresetName);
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

  if (!hasSignedCredentials) {
    return new Promise((resolve, reject) => {
      const body = new URLSearchParams({
        file: data,
        upload_preset: uploadPresetName,
        folder,
      });
      fetch(
        `https://api.cloudinary.com/v1_1/${cloudName}/image/upload`,
        {
          method: 'POST',
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
          body,
        }
      )
        .then(async (response) => {
          const text = await response.text();
          try {
            const payload = JSON.parse(text) as { secure_url?: string; url?: string; error?: { message?: string } };
            if (!response.ok) {
              reject(new Error(payload.error?.message || 'Gagal mengupload foto'));
              return;
            }
            resolve(payload.secure_url || payload.url || '');
          } catch {
            reject(new Error('Respon Cloudinary tidak valid'));
          }
        })
        .catch((error: unknown) => {
          reject(new Error((error as Error)?.message || 'Gagal mengupload foto'));
        });
    });
  }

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
