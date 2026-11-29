import { v2 as cloudinary } from 'cloudinary';

const cloudinaryUrl = process.env.CLOUDINARY_URL || '';
const parts = cloudinaryUrl.replace('cloudinary://', '').split('@');
const [key, secret] = parts[0].split(':');
const cloudName = parts[1];

cloudinary.config({
    cloud_name: cloudName,
    api_key: key,
    api_secret: secret,
});

export const uploadImage = (base64Data: string, folder: string = 'kompasdesa'): Promise<string> => {
    return new Promise((resolve, reject) => {
        cloudinary.uploader.upload(
            base64Data,
            { folder: folder },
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
    