import { Hono } from 'hono';
import { neon } from '@neondatabase/serverless';
import type { Bindings } from '../index';

export const releaseRoutes = new Hono<{ Bindings: Bindings }>();

releaseRoutes.get('/latest', async (c) => {
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`SELECT * FROM app_releases ORDER BY published_at DESC LIMIT 1`;
  if (rows.length === 0) {
    return c.json({ version: '1.1.0', changelog: 'Rilis perdana Sonara', is_mandatory: false });
  }
  return c.json(rows[0]);
});

releaseRoutes.post('/publish', async (c) => {
  const role = (c.req.header('x-sonara-role') ?? c.req.header('x-user-role') ?? '').toLowerCase().trim();
  if (role !== 'owner') {
    return c.json({ error: 'Forbidden: hanya Owner yang dapat menerbitkan rilis' }, 403);
  }
  const body = await c.req.json();
  const sql = neon(c.env.DATABASE_URL);
  const [release] = await sql`
    INSERT INTO app_releases (version, changelog, apk_arm64_url, apk_arm32_url, windows_url, macos_url, ios_url, is_mandatory)
    VALUES (${body.version}, ${body.changelog ?? ''}, ${body.apk_arm64_url ?? null}, ${body.apk_arm32_url ?? null}, ${body.windows_url ?? null}, ${body.macos_url ?? null}, ${body.ios_url ?? null}, ${body.is_mandatory ?? false})
    RETURNING *
  `;
  return c.json({ release }, 201);
});
