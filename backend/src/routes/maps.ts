import { Hono } from 'hono';
import { neon } from '@neondatabase/serverless';
import type { Bindings } from '../index';

export const mapsRoutes = new Hono<{ Bindings: Bindings }>();

mapsRoutes.get('/spots', async (c) => {
  const userId = c.req.query('user_id');
  if (!userId) return c.json({ spots: [] });
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT id, place_name, caption, photo_url, song_title, lat, lng, created_at
    FROM moment_spots
    WHERE user_id = ${userId}::uuid
    ORDER BY created_at DESC
    LIMIT 100
  `;
  return c.json({ spots: rows });
});

mapsRoutes.post('/spots', async (c) => {
  const body = await c.req.json<{
    user_id: string;
    place_name: string;
    caption?: string;
    photo_url?: string;
    song_title?: string;
    lat: number;
    lng: number;
  }>();
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    INSERT INTO moment_spots (user_id, place_name, caption, photo_url, song_title, lat, lng)
    VALUES (
      ${body.user_id}::uuid,
      ${body.place_name},
      ${body.caption ?? ''},
      ${body.photo_url ?? ''},
      ${body.song_title ?? ''},
      ${body.lat},
      ${body.lng}
    )
    RETURNING *
  `;
  return c.json({ spot: rows[0] }, 201);
});

mapsRoutes.get('/vehicles', async (c) => {
  const userId = c.req.query('user_id');
  if (!userId) return c.json({ vehicles: [] });
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    SELECT id, name, vehicle_type, plate, odometer_km, parts_json, updated_at
    FROM ride_vehicles
    WHERE user_id = ${userId}::uuid
    ORDER BY updated_at DESC
  `;
  return c.json({ vehicles: rows });
});

mapsRoutes.post('/trips', async (c) => {
  const body = await c.req.json<{
    user_id: string;
    vehicle_id?: string;
    distance_km: number;
    duration_seconds: number;
    top_speed_kmh: number;
    route_geojson?: unknown;
  }>();
  const sql = neon(c.env.DATABASE_URL);
  const rows = await sql`
    INSERT INTO ride_trips (user_id, vehicle_id, distance_km, duration_seconds, top_speed_kmh, route_geojson)
    VALUES (
      ${body.user_id}::uuid,
      ${body.vehicle_id ?? null}::uuid,
      ${body.distance_km},
      ${body.duration_seconds},
      ${body.top_speed_kmh},
      ${JSON.stringify(body.route_geojson ?? [])}::jsonb
    )
    RETURNING *
  `;
  return c.json({ trip: rows[0] }, 201);
});
