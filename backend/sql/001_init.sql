-- Sonara Database Schema (Neon PostgreSQL)
-- Jalankan file ini di Neon SQL Editor

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- 1. Users (Role level aplikasi dikunci dari Clerk JWT / DB, tidak bisa diubah bebas di UI)
CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  clerk_id TEXT UNIQUE NOT NULL,
  email TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  role TEXT NOT NULL DEFAULT 'user' CHECK (role IN ('owner', 'admin', 'user')),
  education_mode TEXT NOT NULL DEFAULT 'kuliah' CHECK (education_mode IN ('sekolah', 'kuliah')),
  storage_limit_mb INTEGER NOT NULL DEFAULT 512,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 2. Schedule Media (Pin foto KRS / Jadwal Sekolah di Cloudflare R2)
CREATE TABLE IF NOT EXISTS schedule_media (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title TEXT NOT NULL DEFAULT 'Jadwal Utama',
  image_url TEXT NOT NULL,
  is_pinned BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 3. Courses (Folder Matkul / Mapel pribadi tiap user, termasuk Preset Audio per Matkul)
CREATE TABLE IF NOT EXISTS courses (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  instructor TEXT NOT NULL DEFAULT '',
  day_of_week TEXT NOT NULL DEFAULT 'Senin',
  start_time TEXT NOT NULL DEFAULT '08:00',
  end_time TEXT NOT NULL DEFAULT '10:00',
  room TEXT NOT NULL DEFAULT '',
  credits INTEGER NOT NULL DEFAULT 2,
  color_hex TEXT NOT NULL DEFAULT '#1C2B5A',
  audio_track_id TEXT,
  audio_eq_preset TEXT NOT NULL DEFAULT 'Jernih',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 4. Meetings (Otomatis dibuat Pertemuan 1-16 saat course dibuat)
CREATE TABLE IF NOT EXISTS meetings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  course_id UUID NOT NULL REFERENCES courses(id) ON DELETE CASCADE,
  meeting_number INTEGER NOT NULL CHECK (meeting_number BETWEEN 1 AND 16),
  topic TEXT NOT NULL DEFAULT '',
  is_completed BOOLEAN NOT NULL DEFAULT FALSE,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE(course_id, meeting_number)
);

-- 5. Meeting Items (Materi, catatan, tugas per pertemuan dengan dukungan Pin)
CREATE TABLE IF NOT EXISTS meeting_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  meeting_id UUID NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
  item_type TEXT NOT NULL CHECK (item_type IN ('materi', 'catatan', 'soal', 'jawaban')),
  title TEXT NOT NULL,
  notes TEXT NOT NULL DEFAULT '',
  file_url TEXT,
  file_name TEXT,
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 6. Session Q&A (Pertanyaan & jawaban per pertemuan)
CREATE TABLE IF NOT EXISTS session_qna (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  meeting_id UUID NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
  question TEXT NOT NULL,
  answer TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'unanswered' CHECK (status IN ('unanswered', 'answered')),
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 7. Drive Links (Tautan Google Drive / cloud per pertemuan)
CREATE TABLE IF NOT EXISTS drive_links (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  meeting_id UUID NOT NULL REFERENCES meetings(id) ON DELETE CASCADE,
  label TEXT NOT NULL,
  url TEXT NOT NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 8. Focus Sessions (Riwayat Focus Timer / Pomodoro pribadi user)
CREATE TABLE IF NOT EXISTS focus_sessions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  course_id UUID REFERENCES courses(id) ON DELETE SET NULL,
  duration_minutes INTEGER NOT NULL DEFAULT 25,
  completed BOOLEAN NOT NULL DEFAULT TRUE,
  started_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 9. User Settings Backup (Sinkron tema, EQ, AutoEQ, Ruang Belajar lintas perangkat)
CREATE TABLE IF NOT EXISTS user_settings_backup (
  user_id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  settings_json JSONB NOT NULL DEFAULT '{}'::jsonb,
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 10. App Releases (In-App Auto Updater lintas 4 OS)
CREATE TABLE IF NOT EXISTS app_releases (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  version TEXT UNIQUE NOT NULL,
  changelog TEXT NOT NULL DEFAULT '',
  apk_arm64_url TEXT,
  apk_arm32_url TEXT,
  windows_url TEXT,
  macos_url TEXT,
  ios_url TEXT,
  is_mandatory BOOLEAN NOT NULL DEFAULT FALSE,
  published_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 11. App Announcements (Pengumuman resmi dari Owner & Admin ke seluruh user Sonara)
CREATE TABLE IF NOT EXISTS app_announcements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  author_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  body TEXT NOT NULL,
  severity TEXT NOT NULL DEFAULT 'info' CHECK (severity IN ('info', 'update', 'warning')),
  is_pinned BOOLEAN NOT NULL DEFAULT FALSE,
  published_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- 12. User Reports (Laporan bug/masalah/saran dari user ke Panel Owner & Admin)
CREATE TABLE IF NOT EXISTS user_reports (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  reporter_user_id UUID REFERENCES users(id) ON DELETE SET NULL,
  reporter_name TEXT NOT NULL DEFAULT 'Pengguna Sonara',
  category TEXT NOT NULL DEFAULT 'bug' CHECK (category IN ('bug', 'audio', 'belajar', 'saran', 'lainnya')),
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  device_info TEXT NOT NULL DEFAULT '',
  status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'in_progress', 'resolved', 'dismissed')),
  admin_note TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Trigger otomatis membuat Pertemuan 1 sampai 16 setiap kali folder matkul/mapel dibuat
CREATE OR REPLACE FUNCTION create_default_meetings()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO meetings (course_id, meeting_number, topic)
  SELECT NEW.id, gs, 'Pertemuan ' || gs
  FROM generate_series(1, 16) AS gs;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_create_default_meetings ON courses;
CREATE TRIGGER trg_create_default_meetings
AFTER INSERT ON courses
FOR EACH ROW
EXECUTE FUNCTION create_default_meetings();
