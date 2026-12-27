-- Sonara v1.2.0 Migration: Interactive Maps, Foto Spot & RideCheck Suite
-- Jalankan setelah 001_init.sql di Neon SQL Editor

CREATE TABLE IF NOT EXISTS moment_spots (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  place_name TEXT NOT NULL,
  caption TEXT NOT NULL DEFAULT '',
  photo_url TEXT NOT NULL DEFAULT '',
  song_title TEXT NOT NULL DEFAULT '',
  lat DOUBLE PRECISION NOT NULL,
  lng DOUBLE PRECISION NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ride_vehicles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  vehicle_type TEXT NOT NULL DEFAULT 'Motor',
  plate TEXT NOT NULL DEFAULT '',
  odometer_km INTEGER NOT NULL DEFAULT 0,
  parts_json JSONB NOT NULL DEFAULT '[]'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS ride_trips (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  vehicle_id UUID REFERENCES ride_vehicles(id) ON DELETE SET NULL,
  distance_km DOUBLE PRECISION NOT NULL DEFAULT 0,
  duration_seconds INTEGER NOT NULL DEFAULT 0,
  top_speed_kmh DOUBLE PRECISION NOT NULL DEFAULT 0,
  route_geojson JSONB NOT NULL DEFAULT '[]'::jsonb,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);
