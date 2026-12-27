import { Hono } from 'hono';
import type { Bindings } from '../index';

export const storageRoutes = new Hono<{ Bindings: Bindings }>();

storageRoutes.post('/upload', async (c) => {
  const userId = c.req.header('x-user-id');
  if (!userId) return c.json({ error: 'Unauthorized' }, 401);
  const bucket = c.env.SONARA_FILES;
  if (!bucket) {
    return c.json({ error: 'R2 bucket belum dikonfigurasi di wrangler.toml' }, 503);
  }
  const rawName = (c.req.query('key') ?? `file_${Date.now()}`).replace(/[^a-zA-Z0-9._-]/g, '_');
  const safeUser = userId.replace(/[^a-zA-Z0-9_-]/g, '_');
  const key = `users/${safeUser}/${rawName}`;
  const body = await c.req.arrayBuffer();
  await bucket.put(key, body, {
    httpMetadata: {
      contentType: c.req.header('content-type') ?? 'application/octet-stream',
    },
  });
  return c.json({ ok: true, key }, 201);
});
