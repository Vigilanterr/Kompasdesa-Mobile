/**
 * @openapi
 * /api/auth/register:
 *   post:
 *     tags: [Auth]
 *     summary: Registrasi user baru (email/password)
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [nama, email, password, role]
 *             properties:
 *               nama: { type: string, example: "Budi Santoso" }
 *               email: { type: string, format: email, example: "budi@example.com" }
 *               password: { type: string, minLength: 6, example: "rahasia123" }
 *               role: { type: string, enum: [pembeli, petani], example: "pembeli" }
 *     responses:
 *       201:
 *         description: Registrasi berhasil
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 message: { type: string, example: "Registrasi berhasil" }
 *                 user:
 *                   type: object
 *                   properties:
 *                     id: { type: integer }
 *                     nama: { type: string }
 *                     email: { type: string }
 *                     role: { type: string }
 *       400:
 *         description: Input tidak valid / email telah terdaftar
 */

/**
 * @openapi
 * /api/auth/login:
 *   post:
 *     tags: [Auth]
 *     summary: Login dan dapatkan JWT KompasDesa
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [email, password]
 *             properties:
 *               email: { type: string, format: email, example: "budi@example.com" }
 *               password: { type: string, example: "rahasia123" }
 *     responses:
 *       200:
 *         description: Login berhasil
 *         content:
 *           application/json:
 *             schema:
 *               type: object
 *               properties:
 *                 message: { type: string, example: "Login berhasil" }
 *                 token: { type: string }
 *                 user:
 *                   type: object
 *                   properties:
 *                     id: { type: integer }
 *                     email: { type: string }
 *                     role: { type: string }
 *       401:
 *         description: Email atau password salah
 */

/**
 * @openapi
 * /api/auth/clerk/exchange:
 *   post:
 *     tags: [Auth]
 *     summary: Tukarkan Clerk Session JWT ke JWT KompasDesa
 *     security: [{ bearerAuth: [] }]
 *     description: Header Authorization: Bearer <CLERK_SESSION_JWT>. Untuk login Google melalui Clerk.
 *     responses:
 *       200:
 *         description: Login berhasil / perlu pemilihan role
 *         content:
 *           application/json:
 *             schema:
 *               oneOf:
 *                 - type: object
 *                   properties:
 *                     message: { type: string }
 *                     token: { type: string }
 *                     user: { type: object }
 *                 - type: object
 *                   properties:
 *                     requiresRoleSelection: { type: boolean }
 *                     profile: { type: object }
 *       401:
 *         description: Token Clerk tidak valid atau email belum terverifikasi
 */

/**
 * @openapi
 * /api/auth/clerk/complete-registration:
 *   post:
 *     tags: [Auth]
 *     summary: Selesaikan registrasi Google dengan memilih role
 *     security: [{ bearerAuth: [] }]
 *     description: Header Authorization: Bearer <CLERK_SESSION_JWT>. Body: { role: 'petani'|'pembeli', nama?: string }.
 *     requestBody:
 *       required: true
 *       content:
 *         application/json:
 *           schema:
 *             type: object
 *             required: [role]
 *             properties:
 *               role: { type: string, enum: [petani, pembeli], example: "petani" }
 *               nama: { type: string, example: "Budi Santoso" }
 *     responses:
 *       200:
 *         description: Registrasi berhasil, JWT KompasDesa diterbitkan
 *       400:
 *         description: Role tidak valid
 *       401:
 *         description: Token Clerk tidak valid
 *       409:
 *         description: Konflik akun email
 */
import { Router } from "express";
import { clerkMiddleware } from "@clerk/express";
import { register, login, clerkExchange, clerkCompleteRegistration } from "../controllers/auth.controller";

const router = Router();

router.post('/register', register);
router.post('/login', login);

// Clerk-verified routes (Google sign-in exchange + registration completion).
router.use('/clerk', clerkMiddleware());

router.post('/clerk/exchange', clerkExchange);
router.post('/clerk/complete-registration', clerkCompleteRegistration);

export default router;
