import { Hono } from 'hono';
import { getSql } from '../db/neon';
import type { Bindings } from '../index';

export const authRoutes = new Hono<{ Bindings: Bindings }>();

function toHex(bytes: Uint8Array): string {
  return Array.from(bytes)
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
}

function fromHex(hex: string): Uint8Array {
  const arr = new Uint8Array(hex.length / 2);
  for (let i = 0; i < arr.length; i++) {
    arr[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  return arr;
}

async function hashPassword(password: string): Promise<string> {
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(password),
    'PBKDF2',
    false,
    ['deriveBits']
  );
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt, iterations: 100000, hash: 'SHA-256' },
    key,
    256
  );
  return `${toHex(salt)}:${toHex(new Uint8Array(bits))}`;
}

async function verifyPassword(password: string, stored: string): Promise<boolean> {
  const parts = stored.split(':');
  if (parts.length !== 2) return false;
  const salt = fromHex(parts[0]);
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(password),
    'PBKDF2',
    false,
    ['deriveBits']
  );
  const bits = await crypto.subtle.deriveBits(
    { name: 'PBKDF2', salt, iterations: 100000, hash: 'SHA-256' },
    key,
    256
  );
  return toHex(new Uint8Array(bits)) === parts[1];
}

function b64url(input: string): string {
  return btoa(input).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

async function signToken(
  payload: Record<string, unknown>,
  secret: string
): Promise<string> {
  const header = b64url(JSON.stringify({ alg: 'HS256', typ: 'JWT' }));
  const body = b64url(
    JSON.stringify({
      ...payload,
      iat: Math.floor(Date.now() / 1000),
      exp: Math.floor(Date.now() / 1000) + 60 * 60 * 24 * 30,
    })
  );
  const data = `${header}.${body}`;
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(data));
  const sigStr = btoa(String.fromCharCode(...new Uint8Array(sig)))
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
  return `${data}.${sigStr}`;
}

async function verifyToken(
  token: string,
  secret: string
): Promise<Record<string, unknown> | null> {
  const parts = token.split('.');
  if (parts.length !== 3) return null;
  const data = `${parts[0]}.${parts[1]}`;
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const expected = await crypto.subtle.sign(
    'HMAC',
    key,
    new TextEncoder().encode(data)
  );
  const expectedStr = btoa(String.fromCharCode(...new Uint8Array(expected)))
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/, '');
  if (expectedStr !== parts[2]) return null;
  try {
    const json = atob(parts[1].replace(/-/g, '+').replace(/_/g, '/'));
    const parsed = JSON.parse(json) as Record<string, unknown>;
    if (typeof parsed.exp === 'number' && parsed.exp < Date.now() / 1000) {
      return null;
    }
    return parsed;
  } catch {
    return null;
  }
}

// POST /api/auth/register
authRoutes.post('/register', async (c) => {
  const body = await c.req.json<{
    name?: string;
    email?: string;
    password?: string;
  }>();
  const name = (body.name ?? '').trim();
  const email = (body.email ?? '').trim().toLowerCase();
  const password = body.password ?? '';

  if (name.length < 2) {
    return c.json({ error: 'Nama minimal 2 karakter.' }, 400);
  }
  if (!email.includes('@')) {
    return c.json({ error: 'Format email tidak valid.' }, 400);
  }
  if (password.length < 6) {
    return c.json({ error: 'Kata sandi minimal 6 karakter.' }, 400);
  }

  const sql = getSql(c.env.DATABASE_URL);
  const existing = await sql`
    SELECT id FROM users WHERE LOWER(email) = ${email} LIMIT 1
  `;
  if (existing.length > 0) {
    return c.json({ error: 'Email sudah terdaftar. Silakan masuk.' }, 409);
  }

  const ownerEmail = (c.env.OWNER_EMAIL ?? '').trim().toLowerCase();
  const role = ownerEmail && email === ownerEmail ? 'owner' : 'user';
  const pwHash = await hashPassword(password);
  const id = `usr_${crypto.randomUUID().replace(/-/g, '').slice(0, 16)}`;

  const [created] = await sql`
    INSERT INTO users (id, email, name, role, password_hash)
    VALUES (${id}, ${email}, ${name}, ${role}, ${pwHash})
    RETURNING id, email, name, role
  `;

  const secret =
    c.env.AUTH_JWT_SECRET || c.env.CLERK_SECRET_KEY || 'sonara-dev-secret';
  const token = await signToken(
    { sub: created.id, email: created.email, role: created.role },
    secret
  );

  return c.json({ token, user: created }, 201);
});

// POST /api/auth/login
authRoutes.post('/login', async (c) => {
  const body = await c.req.json<{ email?: string; password?: string }>();
  const email = (body.email ?? '').trim().toLowerCase();
  const password = body.password ?? '';

  if (!email || !password) {
    return c.json({ error: 'Email dan kata sandi wajib diisi.' }, 400);
  }

  const sql = getSql(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT id, email, name, role, password_hash
    FROM users
    WHERE LOWER(email) = ${email}
    LIMIT 1
  `;
  if (rows.length === 0 || !rows[0].password_hash) {
    return c.json({ error: 'Email atau kata sandi salah.' }, 401);
  }

  const valid = await verifyPassword(password, String(rows[0].password_hash));
  if (!valid) {
    return c.json({ error: 'Email atau kata sandi salah.' }, 401);
  }

  const user = {
    id: rows[0].id,
    email: rows[0].email,
    name: rows[0].name,
    role: rows[0].role,
  };
  const secret =
    c.env.AUTH_JWT_SECRET || c.env.CLERK_SECRET_KEY || 'sonara-dev-secret';
  const token = await signToken(
    { sub: user.id, email: user.email, role: user.role },
    secret
  );

  return c.json({ token, user });
});

// GET /api/auth/me
authRoutes.get('/me', async (c) => {
  const auth = c.req.header('authorization') ?? '';
  const token = auth.startsWith('Bearer ') ? auth.slice(7).trim() : '';
  if (!token) {
    return c.json({ error: 'Token tidak ditemukan.' }, 401);
  }

  const secret =
    c.env.AUTH_JWT_SECRET || c.env.CLERK_SECRET_KEY || 'sonara-dev-secret';
  const payload = await verifyToken(token, secret);
  if (!payload || typeof payload.sub !== 'string') {
    return c.json({ error: 'Sesi tidak valid atau kedaluwarsa.' }, 401);
  }

  const sql = getSql(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT id, email, name, role
    FROM users
    WHERE id = ${payload.sub}
    LIMIT 1
  `;
  if (rows.length === 0) {
    return c.json({ error: 'Akun tidak ditemukan.' }, 404);
  }
  return c.json({ user: rows[0] });
});
