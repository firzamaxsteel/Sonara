import { Hono } from 'hono';
import { neon } from '@neondatabase/serverless';
import type { Bindings } from '../index';

export const adminRoutes = new Hono<{ Bindings: Bindings }>();

function getRole(headerVal: string | undefined): 'owner' | 'admin' | 'user' {
  const clean = (headerVal ?? '').toLowerCase().trim();
  if (clean === 'owner') return 'owner';
  if (clean === 'admin') return 'admin';
  return 'user';
}

// Daftar Owner & Admin aplikasi (khusus owner / admin)
adminRoutes.get('/admin/team', async (c) => {
  const role = getRole(c.req.header('x-sonara-role'));
  if (role === 'user') {
    return c.json({ error: 'Akses ditolak. Khusus Owner atau Admin aplikasi.' }, 403);
  }
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT id, email, name, role, created_at
    FROM users
    WHERE role IN ('owner', 'admin')
    ORDER BY CASE WHEN role = 'owner' THEN 0 ELSE 1 END, created_at ASC
  `;
  return c.json({ team: rows });
});

// Tambah atau ubah role menjadi admin (khusus owner)
adminRoutes.post('/admin/team', async (c) => {
  const role = getRole(c.req.header('x-sonara-role'));
  if (role !== 'owner') {
    return c.json({ error: 'Hanya Owner yang dapat menambah atau mencabut Admin.' }, 403);
  }
  const body = await c.req.json<{ email: string; role?: 'admin' | 'user' }>();
  const targetRole = body.role === 'user' ? 'user' : 'admin';
  const sql = neon(c.env.DATABASE_URL);
  const updated = await sql`
    UPDATE users
    SET role = ${targetRole}, updated_at = NOW()
    WHERE LOWER(email) = LOWER(${body.email}) AND role <> 'owner'
    RETURNING id, email, name, role
  `;
  if (!updated.length) {
    return c.json({ error: 'Akun tidak ditemukan atau merupakan Owner utama.' }, 404);
  }
  return c.json({ member: updated[0] });
});

// Ambil semua pengumuman (semua user)
adminRoutes.get('/announcements', async (c) => {
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT id, title, body, severity, is_pinned, published_at
    FROM app_announcements
    ORDER BY is_pinned DESC, published_at DESC
    LIMIT 50
  `;
  return c.json({ announcements: rows });
});

// Terbitkan pengumuman baru (owner / admin)
adminRoutes.post('/admin/announcements', async (c) => {
  const role = getRole(c.req.header('x-sonara-role'));
  if (role === 'user') {
    return c.json({ error: 'Akses ditolak.' }, 403);
  }
  const body = await c.req.json<{
    title: string;
    body: string;
    severity?: 'info' | 'update' | 'warning';
    is_pinned?: boolean;
  }>();
  const sql = neon(c.env.DATABASE_URL);
  const created = await sql`
    INSERT INTO app_announcements (title, body, severity, is_pinned)
    VALUES (${body.title}, ${body.body}, ${body.severity ?? 'info'}, ${body.is_pinned ?? false})
    RETURNING *
  `;
  return c.json({ announcement: created[0] }, 201);
});

// Hapus pengumuman (owner / admin)
adminRoutes.delete('/admin/announcements/:id', async (c) => {
  const role = getRole(c.req.header('x-sonara-role'));
  if (role === 'user') {
    return c.json({ error: 'Akses ditolak.' }, 403);
  }
  const sql = neon(c.env.DATABASE_URL);
  await sql`DELETE FROM app_announcements WHERE id = ${c.req.param('id')}`;
  return c.json({ deleted: true });
});

// Kirim laporan masalah dari user mana pun
adminRoutes.post('/reports', async (c) => {
  const body = await c.req.json<{
    reporter_name?: string;
    category?: 'bug' | 'audio' | 'belajar' | 'saran' | 'lainnya';
    title: string;
    description: string;
    device_info?: string;
  }>();
  const sql = neon(c.env.DATABASE_URL);
  const created = await sql`
    INSERT INTO user_reports (reporter_name, category, title, description, device_info)
    VALUES (
      ${body.reporter_name ?? 'Pengguna Sonara'},
      ${body.category ?? 'bug'},
      ${body.title},
      ${body.description},
      ${body.device_info ?? ''}
    )
    RETURNING *
  `;
  return c.json({ report: created[0] }, 201);
});

// Daftar laporan masuk (owner / admin)
adminRoutes.get('/admin/reports', async (c) => {
  const role = getRole(c.req.header('x-sonara-role'));
  if (role === 'user') {
    return c.json({ error: 'Akses ditolak.' }, 403);
  }
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT * FROM user_reports
    ORDER BY CASE WHEN status = 'open' THEN 0 WHEN status = 'in_progress' THEN 1 ELSE 2 END, created_at DESC
    LIMIT 100
  `;
  return c.json({ reports: rows });
});

// Perbarui status laporan (owner / admin)
adminRoutes.patch('/admin/reports/:id', async (c) => {
  const role = getRole(c.req.header('x-sonara-role'));
  if (role === 'user') {
    return c.json({ error: 'Akses ditolak.' }, 403);
  }
  const body = await c.req.json<{ status: string; admin_note?: string }>();
  const sql = neon(c.env.DATABASE_URL);
  const updated = await sql`
    UPDATE user_reports
    SET status = ${body.status}, admin_note = ${body.admin_note ?? ''}, updated_at = NOW()
    WHERE id = ${c.req.param('id')}
    RETURNING *
  `;
  return c.json({ report: updated[0] ?? null });
});
