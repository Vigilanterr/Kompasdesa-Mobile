import pool from "../config/db";
import { Request, Response } from "express";
import bcrypt from "bcrypt";
import { getAuth, clerkClient } from "@clerk/express";
import { loginSchema, registerSchema } from "../validations/auth.validations";
import { publicUser, signKompasDesaJwt } from "../utils/kompasdesa-jwt";

const ALLOWED_ROLES = new Set(["petani", "pembeli"]);

function clerkUserId(req: Request): string | null {
  const auth = getAuth(req);
  return auth?.userId ?? null;
}

async function verifiedPrimaryEmail(userId: string): Promise<{ email: string; nama: string | null }> {
  const u = await clerkClient.users.getUser(userId);
  const primary = u.emailAddresses.find((e) => e.id === u.primaryEmailAddressId) ?? u.emailAddresses[0];
  if (!primary || primary.verification?.status !== "verified") {
    throw Object.assign(new Error("Email Google belum terverifikasi"), { status: 403 });
  }
  const nama = [u.firstName, u.lastName].filter(Boolean).join(" ").trim() || u.username || null;
  return { email: primary.emailAddress.toLowerCase(), nama };
}

function issueLogin(res: Response, user: Record<string, unknown>, message = "Login berhasil") {
  const role = String(user.role);
  if (!ALLOWED_ROLES.has(role)) {
    res.status(403).json({ error: "Role akun tidak valid" });
    return;
  }
  const token = signKompasDesaJwt({ id: Number(user.id), email: String(user.email), role });
  res.status(200).json({ message, token, user: { ...publicUser(user), auth_provider: user.clerk_user_id ? "clerk" : "local" } });
}

export const login = async (req: Request, res: Response) => {
  const parsed = loginSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Input tidak valid" });
    return;
  }
  const { email, password } = parsed.data;

  try {
    const result = await pool.query("SELECT * FROM users WHERE email = $1", [email]);
    const user = result.rows[0];

    if (!user || typeof user.password !== "string" || !user.password) {
      res.status(401).json({ error: "Email atau password salah" });
      return;
    }

    const ok = await bcrypt.compare(password, user.password);
    if (!ok) {
      res.status(401).json({ error: "Email atau password salah" });
      return;
    }

    issueLogin(res, user);
  } catch (error) {
    console.error("Error saat login:", error);
    res.status(500).json({ error: "Terjadi kesalahan pada server" });
  }
};

export const register = async (req: Request, res: Response) => {
  const parsed = registerSchema.safeParse(req.body);
  if (!parsed.success) {
    res.status(400).json({ error: "Input tidak valid" });
    return;
  }
  const { nama, email, password, role } = parsed.data;

  try {
    const emailNorm = email.toLowerCase();
    const checkAvailable = await pool.query("SELECT id FROM users WHERE email = $1", [emailNorm]);
    if (checkAvailable.rows.length > 0) {
      res.status(400).json({ error: "Email telah terdaftar" });
      return;
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const result = await pool.query(
      "INSERT INTO users (nama, email, password, role) VALUES ($1, $2, $3, $4) RETURNING id, nama, email, role, profile_image, clerk_user_id",
      [nama, emailNorm, hashedPassword, role]
    );

    res.status(201).json({ message: "Registrasi berhasil", user: publicUser(result.rows[0]) });
  } catch (error: any) {
    if (error?.code === "23505") {
      res.status(400).json({ error: "Email telah terdaftar" });
      return;
    }
    console.error("Error saat register:", error);
    res.status(500).json({ error: "Terjadi kesalahan pada server" });
  }
};

export const clerkExchange = async (req: Request, res: Response) => {
  const userId = clerkUserId(req);
  if (!userId) {
    res.status(401).json({ error: "Token Clerk diperlukan" });
    return;
  }

  let identity: { email: string; nama: string | null };
  try {
    identity = await verifiedPrimaryEmail(userId);
  } catch (err: any) {
    const status = err?.status === 403 ? 403 : 401;
    res.status(status).json({ error: status === 403 ? "Email Google belum terverifikasi" : "Token Clerk tidak valid" });
    return;
  }

  const client = await pool.connect();
  try {
    await client.query("BEGIN");

    const byClerk = await client.query("SELECT * FROM users WHERE clerk_user_id = $1 LIMIT 1", [userId]);
    if (byClerk.rows[0]) {
      await client.query("COMMIT");
      issueLogin(res, byClerk.rows[0]);
      return;
    }

    const byEmail = await client.query("SELECT * FROM users WHERE email = $1 LIMIT 1 FOR UPDATE", [identity.email]);
    if (byEmail.rows[0]) {
      const existing = byEmail.rows[0];
      if (existing.clerk_user_id && existing.clerk_user_id !== userId) {
        await client.query("ROLLBACK");
        res.status(409).json({ error: "Akun email ini sudah terhubung ke identitas Google lain" });
        return;
      }
      const linked = await client.query(
        "UPDATE users SET clerk_user_id = $1, updated_at = NOW() WHERE id = $2 AND (clerk_user_id IS NULL OR clerk_user_id = $1) RETURNING *",
        [userId, existing.id]
      );
      await client.query("COMMIT");
      issueLogin(res, linked.rows[0] ?? existing);
      return;
    }

    await client.query("ROLLBACK");
    res.status(200).json({
      requiresRoleSelection: true,
      profile: { nama: identity.nama, email: identity.email },
    });
  } catch (error: any) {
    await client.query("ROLLBACK").catch(() => undefined);
    if (error?.code === "23505") {
      // concurrent link/create race: re-read
      const again = await pool.query("SELECT * FROM users WHERE clerk_user_id = $1 LIMIT 1", [userId]);
      if (again.rows[0]) {
        issueLogin(res, again.rows[0]);
        return;
      }
      res.status(409).json({ error: "Konflik data akun. Coba lagi." });
      return;
    }
    console.error("Error clerk exchange:", error);
    res.status(500).json({ error: "Terjadi kesalahan pada server" });
  } finally {
    client.release();
  }
};

export const clerkCompleteRegistration = async (req: Request, res: Response) => {
  const userId = clerkUserId(req);
  if (!userId) {
    res.status(401).json({ error: "Token Clerk diperlukan" });
    return;
  }

  const role = typeof req.body?.role === "string" ? req.body.role.trim().toLowerCase() : "";
  const namaInput = typeof req.body?.nama === "string" ? req.body.nama.trim() : "";
  if (!ALLOWED_ROLES.has(role)) {
    res.status(400).json({ error: "Role tidak valid" });
    return;
  }

  let identity: { email: string; nama: string | null };
  try {
    identity = await verifiedPrimaryEmail(userId);
  } catch (err: any) {
    const status = err?.status === 403 ? 403 : 401;
    res.status(status).json({ error: status === 403 ? "Email Google belum terverifikasi" : "Token Clerk tidak valid" });
    return;
  }

  const nama = namaInput || identity.nama;
  if (!nama || nama.length < 3) {
    res.status(400).json({ error: "Nama minimal 3 karakter" });
    return;
  }

  const client = await pool.connect();
  try {
    await client.query("BEGIN");

    const byClerk = await client.query("SELECT * FROM users WHERE clerk_user_id = $1 LIMIT 1", [userId]);
    if (byClerk.rows[0]) {
      await client.query("COMMIT");
      issueLogin(res, byClerk.rows[0]);
      return;
    }

    const byEmail = await client.query("SELECT * FROM users WHERE email = $1 LIMIT 1 FOR UPDATE", [identity.email]);
    if (byEmail.rows[0]) {
      const existing = byEmail.rows[0];
      if (existing.clerk_user_id && existing.clerk_user_id !== userId) {
        await client.query("ROLLBACK");
        res.status(409).json({ error: "Akun email ini sudah terhubung ke identitas Google lain" });
        return;
      }
      // Existing local account: link, keep role/data. Do NOT auto-change role.
      const linked = await client.query(
        "UPDATE users SET clerk_user_id = $1, nama = COALESCE(NULLIF(nama, ''), $2), updated_at = NOW() WHERE id = $3 RETURNING *",
        [userId, nama, existing.id]
      );
      await client.query("COMMIT");
      issueLogin(res, linked.rows[0]);
      return;
    }

    const created = await client.query(
      "INSERT INTO users (nama, email, password, role, clerk_user_id) VALUES ($1, $2, NULL, $3, $4) RETURNING *",
      [nama, identity.email, role, userId]
    );
    await client.query("COMMIT");
    issueLogin(res, created.rows[0], "Registrasi berhasil");
  } catch (error: any) {
    await client.query("ROLLBACK").catch(() => undefined);
    if (error?.code === "23505") {
      const again = await pool.query("SELECT * FROM users WHERE clerk_user_id = $1 OR email = $2 LIMIT 1", [userId, identity.email]);
      if (again.rows[0]) {
        if (again.rows[0].clerk_user_id === userId) {
          issueLogin(res, again.rows[0]);
          return;
        }
        if (again.rows[0].clerk_user_id && again.rows[0].clerk_user_id !== userId) {
          res.status(409).json({ error: "Akun email ini sudah terhubung ke identitas Google lain" });
          return;
        }
        res.status(409).json({ error: "Konflik data akun. Coba lagi." });
        return;
      }
      res.status(409).json({ error: "Konflik data akun. Coba lagi." });
      return;
    }
    console.error("Error clerk complete registration:", error);
    res.status(500).json({ error: "Terjadi kesalahan pada server" });
  } finally {
    client.release();
  }
};

