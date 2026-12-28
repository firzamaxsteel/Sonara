-- Sonara v1.3: Dual-Stream Music Mapping (Audio Topic + MV) & Synced Lyrics Cache
CREATE TABLE IF NOT EXISTS music_stream_cache (
  track_key TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  artist TEXT NOT NULL,
  album TEXT NOT NULL DEFAULT '',
  duration_ms INT NOT NULL DEFAULT 0,
  artwork_url TEXT NOT NULL DEFAULT '',
  audio_video_id TEXT NOT NULL DEFAULT '',
  mv_video_id TEXT NOT NULL DEFAULT '',
  synced_lrc TEXT NOT NULL DEFAULT '',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_music_stream_cache_updated
  ON music_stream_cache (updated_at DESC);
