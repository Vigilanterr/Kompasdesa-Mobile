import jwt from "jsonwebtoken";

export type AppJwtPayload = { id: number; email: string; role: string };

export function signKompasDesaJwt(payload: AppJwtPayload): string {
  const secret = process.env.JWT_SECRET;
  if (!secret) throw new Error("JWT_SECRET tidak dikonfigurasi");
  return jwt.sign(payload, secret, { expiresIn: "7d" });
}

export function publicUser(row: Record<string, unknown>) {
  return {
    id: row.id,
    nama: row.nama ?? null,
    email: row.email,
    role: row.role,
    profile_image: row.profile_image ?? null,
  };
}
