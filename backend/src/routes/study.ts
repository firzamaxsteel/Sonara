import { Hono } from 'hono';
import { neon } from '@neondatabase/serverless';
import type { Bindings } from '../index';

export const studyRoutes = new Hono<{ Bindings: Bindings }>();

studyRoutes.get('/courses', async (c) => {
  const userId = c.req.header('x-user-id');
  if (!userId) return c.json({ error: 'Unauthorized' }, 401);
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`SELECT * FROM courses WHERE user_id = ${userId} ORDER BY created_at DESC`;
  return c.json({ courses: rows });
});

studyRoutes.post('/courses', async (c) => {
  const userId = c.req.header('x-user-id');
  if (!userId) return c.json({ error: 'Unauthorized' }, 401);
  const body = await c.req.json();
  const sql = neon(c.env.DATABASE_URL);
  const [course] = await sql`
    INSERT INTO courses (user_id, name, instructor, day_of_week, start_time, end_time, room, credits, color_hex)
    VALUES (${userId}, ${body.name}, ${body.instructor ?? ''}, ${body.day_of_week ?? 'Senin'}, ${body.start_time ?? '08:00'}, ${body.end_time ?? '10:00'}, ${body.room ?? ''}, ${body.credits ?? 2}, ${body.color_hex ?? '#1C2B5A'})
    RETURNING *
  `;
  return c.json({ course }, 201);
});

studyRoutes.get('/courses/:courseId/meetings', async (c) => {
  const userId = c.req.header('x-user-id');
  if (!userId) return c.json({ error: 'Unauthorized' }, 401);
  const courseId = c.req.param('courseId');
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT m.*
    FROM meetings m
    JOIN courses cs ON cs.id = m.course_id
    WHERE m.course_id = ${courseId} AND cs.user_id = ${userId}
    ORDER BY m.meeting_number ASC
  `;
  return c.json({ meetings: rows });
});

studyRoutes.post('/meetings/:meetingId/items', async (c) => {
  const userId = c.req.header('x-user-id');
  if (!userId) return c.json({ error: 'Unauthorized' }, 401);
  const meetingId = c.req.param('meetingId');
  const body = await c.req.json();
  const sql = neon(c.env.DATABASE_URL);
  const owned = await sql`
    SELECT m.id
    FROM meetings m
    JOIN courses cs ON cs.id = m.course_id
    WHERE m.id = ${meetingId} AND cs.user_id = ${userId}
    LIMIT 1
  `;
  if (!owned.length) {
    return c.json({ error: 'Forbidden: pertemuan tidak ditemukan atau bukan milik akun ini' }, 403);
  }
  const [item] = await sql`
    INSERT INTO meeting_items (meeting_id, item_type, title, notes, file_url, file_name)
    VALUES (${meetingId}, ${body.item_type}, ${body.title}, ${body.notes ?? ''}, ${body.file_url ?? null}, ${body.file_name ?? null})
    RETURNING *
  `;
  return c.json({ item }, 201);
});
