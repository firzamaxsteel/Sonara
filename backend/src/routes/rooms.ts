import { Hono } from 'hono';
import { neon } from '@neondatabase/serverless';
import type { Bindings } from '../index';

export const roomsRoutes = new Hono<{ Bindings: Bindings }>();

roomsRoutes.get('/', async (c) => {
  if (!c.env.DATABASE_URL) {
    return c.json({ rooms: [], messages: [] });
  }
  try {
    const sql = neon(c.env.DATABASE_URL);
    const rooms = await sql`
      SELECT id, code, title, host_name, current_track_title, current_track_artist, listener_count, created_at
      FROM listen_rooms
      WHERE is_active = TRUE
      ORDER BY listener_count DESC, created_at DESC
      LIMIT 24
    `;
    const messages = await sql`
      SELECT id, room_id, sender_name, message, created_at
      FROM room_messages
      WHERE room_id = 'general'
      ORDER BY created_at DESC
      LIMIT 40
    `;
    return c.json({ rooms, messages: messages.reverse() });
  } catch (err) {
    return c.json({ rooms: [], messages: [], error: String(err) }, 500);
  }
});

roomsRoutes.post('/', async (c) => {
  if (!c.env.DATABASE_URL) {
    return c.json({ error: 'DATABASE_URL belum dipasang' }, 503);
  }
  const body = (await c.req.json()) as {
    title?: string;
    hostName?: string;
    trackTitle?: string;
    trackArtist?: string;
  };
  const id = `room_${Date.now()}`;
  const code = Math.random().toString(36).substring(2, 8).toUpperCase();
  const title = (body.title || 'Ruang Santai Sonara').trim();
  const hostName = (body.hostName || 'Pengguna Sonara').trim();
  const trackTitle = (body.trackTitle || '').trim();
  const trackArtist = (body.trackArtist || '').trim();

  const sql = neon(c.env.DATABASE_URL);
  await sql`
    INSERT INTO listen_rooms (id, code, title, host_name, current_track_title, current_track_artist)
    VALUES (${id}, ${code}, ${title}, ${hostName}, ${trackTitle}, ${trackArtist})
  `;
  return c.json({ id, code, title, hostName }, 201);
});

roomsRoutes.post('/messages', async (c) => {
  if (!c.env.DATABASE_URL) {
    return c.json({ error: 'DATABASE_URL belum dipasang' }, 503);
  }
  const body = (await c.req.json()) as {
    roomId?: string;
    senderName?: string;
    message?: string;
  };
  const text = (body.message || '').trim();
  if (!text) return c.json({ error: 'Pesan kosong' }, 400);
  const id = `msg_${Date.now()}`;
  const roomId = (body.roomId || 'general').trim();
  const senderName = (body.senderName || 'Pengguna Sonara').trim();

  const sql = neon(c.env.DATABASE_URL);
  await sql`
    INSERT INTO room_messages (id, room_id, sender_name, message)
    VALUES (${id}, ${roomId}, ${senderName}, ${text})
  `;
  return c.json({ id, roomId, senderName, message: text }, 201);
});
