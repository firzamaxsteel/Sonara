import { Hono } from 'hono';
import { neon } from '@neondatabase/serverless';
import type { Bindings } from '../index';

export const musicRoutes = new Hono<{ Bindings: Bindings }>();

interface CatalogTrackItem {
  id: string;
  title: string;
  artist: string;
  album: string;
  durationMs: number;
  artworkUrl: string;
  source: 'spotify' | 'itunes';
}

let cachedSpotifyToken = '';
let cachedSpotifyTokenExp = 0;

async function getSpotifyAccessToken(
  clientId?: string,
  clientSecret?: string
): Promise<string | null> {
  if (!clientId || !clientSecret) return null;
  const now = Date.now();
  if (cachedSpotifyToken && now < cachedSpotifyTokenExp - 30_000) {
    return cachedSpotifyToken;
  }
  try {
    const basic = btoa(`${clientId}:${clientSecret}`);
    const res = await fetch('https://accounts.spotify.com/api/token', {
      method: 'POST',
      headers: {
        Authorization: `Basic ${basic}`,
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: 'grant_type=client_credentials',
    });
    if (!res.ok) return null;
    const data = (await res.json()) as {
      access_token?: string;
      expires_in?: number;
    };
    if (!data.access_token) return null;
    cachedSpotifyToken = data.access_token;
    cachedSpotifyTokenExp = now + (data.expires_in || 3600) * 1000;
    return cachedSpotifyToken;
  } catch {
    return null;
  }
}

function normalizeTrackKey(title: string, artist: string): string {
  return `${artist}__${title}`
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_+|_+$/g, '')
    .slice(0, 120);
}

// 1. Clean HD Metadata Search (Spotify Web API primary -> iTunes HD fallback)
musicRoutes.get('/catalog/search', async (c) => {
  const q = (c.req.query('q') || '').trim();
  const limit = Math.min(Math.max(Number(c.req.query('limit') || 15), 1), 25);
  if (!q) return c.json({ items: [] });

  const token = await getSpotifyAccessToken(
    c.env.SPOTIFY_CLIENT_ID,
    c.env.SPOTIFY_CLIENT_SECRET
  );

  if (token) {
    try {
      const spUrl = new URL('https://api.spotify.com/v1/search');
      spUrl.searchParams.set('q', q);
      spUrl.searchParams.set('type', 'track');
      spUrl.searchParams.set('market', 'ID');
      spUrl.searchParams.set('limit', String(limit));
      const res = await fetch(spUrl.toString(), {
        headers: { Authorization: `Bearer ${token}` },
      });
      if (res.ok) {
        const data = (await res.json()) as {
          tracks?: {
            items?: Array<{
              id: string;
              name: string;
              duration_ms: number;
              artists?: Array<{ name: string }>;
              album?: {
                name?: string;
                images?: Array<{ url: string }>;
              };
            }>;
          };
        };
        const items: CatalogTrackItem[] = (data.tracks?.items || []).map(
          (t) => ({
            id: `sp_${t.id}`,
            title: t.name,
            artist: (t.artists || []).map((a) => a.name).join(', ') || 'Spotify',
            album: t.album?.name || 'Single',
            durationMs: t.duration_ms || 200_000,
            artworkUrl: t.album?.images?.[0]?.url || '',
            source: 'spotify',
          })
        );
        if (items.length > 0) {
          return c.json({ provider: 'spotify', items });
        }
      }
    } catch {
      // Fall through to iTunes HD catalog
    }
  }

  // Zero-key clean catalog fallback via Apple iTunes Search API
  try {
    const itUrl = new URL('https://itunes.apple.com/search');
    itUrl.searchParams.set('term', q);
    itUrl.searchParams.set('entity', 'song');
    itUrl.searchParams.set('country', 'ID');
    itUrl.searchParams.set('limit', String(limit));
    const res = await fetch(itUrl.toString());
    if (!res.ok) return c.json({ items: [], error: `Catalog ${res.status}` }, 502);
    const data = (await res.json()) as {
      results?: Array<{
        trackId?: number;
        trackName?: string;
        artistName?: string;
        collectionName?: string;
        trackTimeMillis?: number;
        artworkUrl100?: string;
      }>;
    };
    const items: CatalogTrackItem[] = (data.results || [])
      .filter((r) => r.trackName && r.artistName)
      .map((r) => ({
        id: `it_${r.trackId || Date.now()}`,
        title: r.trackName!,
        artist: r.artistName!,
        album: r.collectionName || 'Single',
        durationMs: r.trackTimeMillis || 200_000,
        artworkUrl: (r.artworkUrl100 || '').replace('100x100bb', '600x600bb'),
        source: 'itunes',
      }));
    return c.json({ provider: 'itunes', items });
  } catch (err) {
    return c.json({ items: [], error: String(err) }, 500);
  }
});

// 2. Spotify Track / Album / Playlist Link Importer
musicRoutes.get('/spotify/import', async (c) => {
  const rawUrl = (c.req.query('url') || '').trim();
  const match = rawUrl.match(
    /open\.spotify\.com\/(?:intl-[a-z]+\/)?(track|playlist|album)\/([A-Za-z0-9]+)/i
  );
  if (!match) {
    return c.json({ error: 'Tautan Spotify tidak valid', items: [] }, 400);
  }
  const kind = match[1].toLowerCase() as 'track' | 'playlist' | 'album';
  const spId = match[2];

  const token = await getSpotifyAccessToken(
    c.env.SPOTIFY_CLIENT_ID,
    c.env.SPOTIFY_CLIENT_SECRET
  );

  // Tier 1: Official Spotify Web API when keys exist
  if (token) {
    try {
      if (kind === 'track') {
        const res = await fetch(`https://api.spotify.com/v1/tracks/${spId}`, {
          headers: { Authorization: `Bearer ${token}` },
        });
        if (res.ok) {
          const t = (await res.json()) as {
            id: string;
            name: string;
            duration_ms: number;
            artists?: Array<{ name: string }>;
            album?: { name?: string; images?: Array<{ url: string }> };
          };
          return c.json({
            kind,
            collectionTitle: t.name,
            items: [
              {
                id: `sp_${t.id}`,
                title: t.name,
                artist: (t.artists || []).map((a) => a.name).join(', '),
                album: t.album?.name || 'Spotify',
                durationMs: t.duration_ms || 200_000,
                artworkUrl: t.album?.images?.[0]?.url || '',
                source: 'spotify',
              },
            ],
          });
        }
      } else if (kind === 'playlist') {
        const res = await fetch(
          `https://api.spotify.com/v1/playlists/${spId}?fields=name,images,tracks.items(track(id,name,duration_ms,artists(name),album(name,images)))`,
          { headers: { Authorization: `Bearer ${token}` } }
        );
        if (res.ok) {
          const pl = (await res.json()) as {
            name?: string;
            images?: Array<{ url: string }>;
            tracks?: {
              items?: Array<{
                track?: {
                  id?: string;
                  name?: string;
                  duration_ms?: number;
                  artists?: Array<{ name: string }>;
                  album?: { name?: string; images?: Array<{ url: string }> };
                };
              }>;
            };
          };
          const fallbackArt = pl.images?.[0]?.url || '';
          const items = (pl.tracks?.items || [])
            .map((it) => it.track)
            .filter((t): t is NonNullable<typeof t> => Boolean(t && t.name))
            .slice(0, 50)
            .map((t, idx) => ({
              id: `sp_${t.id || idx}`,
              title: t.name!,
              artist: (t.artists || []).map((a) => a.name).join(', ') || 'Spotify',
              album: t.album?.name || pl.name || 'Spotify Playlist',
              durationMs: t.duration_ms || 200_000,
              artworkUrl: t.album?.images?.[0]?.url || fallbackArt,
              source: 'spotify',
            }));
          return c.json({
            kind,
            collectionTitle: pl.name || 'Playlist Spotify',
            items,
          });
        }
      } else if (kind === 'album') {
        const res = await fetch(`https://api.spotify.com/v1/albums/${spId}`, {
          headers: { Authorization: `Bearer ${token}` },
        });
        if (res.ok) {
          const alb = (await res.json()) as {
            name?: string;
            images?: Array<{ url: string }>;
            tracks?: {
              items?: Array<{
                id: string;
                name: string;
                duration_ms: number;
                artists?: Array<{ name: string }>;
              }>;
            };
          };
          const cover = alb.images?.[0]?.url || '';
          const items = (alb.tracks?.items || []).slice(0, 50).map((t) => ({
            id: `sp_${t.id}`,
            title: t.name,
            artist: (t.artists || []).map((a) => a.name).join(', ') || 'Spotify',
            album: alb.name || 'Album',
            durationMs: t.duration_ms || 200_000,
            artworkUrl: cover,
            source: 'spotify',
          }));
          return c.json({
            kind,
            collectionTitle: alb.name || 'Album Spotify',
            items,
          });
        }
      }
    } catch {
      // Fall through to zero-key public embed parser
    }
  }

  // Tier 2: Zero-key public Spotify Embed JSON extraction
  try {
    const embedRes = await fetch(
      `https://open.spotify.com/embed/${kind}/${spId}`,
      {
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        },
      }
    );
    if (embedRes.ok) {
      const html = await embedRes.text();
      const nextMatch = html.match(
        /<script id="__NEXT_DATA__" type="application\/json">([\s\S]*?)<\/script>/
      );
      if (nextMatch?.[1]) {
        const parsed = JSON.parse(nextMatch[1]) as {
          props?: {
            pageProps?: {
              state?: {
                data?: {
                  entity?: {
                    name?: string;
                    title?: string;
                    subtitle?: string;
                    duration?: number;
                    coverArt?: { sources?: Array<{ url: string }> };
                    visualIdentity?: { image?: Array<{ url: string }> };
                    trackList?: Array<{
                      uri?: string;
                      title?: string;
                      subtitle?: string;
                      duration?: number;
                    }>;
                  };
                };
              };
            };
          };
        };
        const entity = parsed.props?.pageProps?.state?.data?.entity;
        if (entity) {
          const collectionTitle =
            entity.name || entity.title || 'Koleksi Spotify';
          const cover =
            entity.coverArt?.sources?.[0]?.url ||
            entity.visualIdentity?.image?.[0]?.url ||
            '';
          if (entity.trackList && entity.trackList.length > 0) {
            const items = entity.trackList.slice(0, 50).map((tr, i) => ({
              id: `sp_${(tr.uri || '').split(':').pop() || `${spId}_${i}`}`,
              title: tr.title || `Track ${i + 1}`,
              artist: (tr.subtitle || 'Spotify').replace(/\u00a0/g, ' '),
              album: collectionTitle,
              durationMs: tr.duration || 200_000,
              artworkUrl: cover,
              source: 'spotify',
            }));
            return c.json({ kind, collectionTitle, items });
          }
          if (entity.title) {
            return c.json({
              kind,
              collectionTitle,
              items: [
                {
                  id: `sp_${spId}`,
                  title: entity.title,
                  artist: entity.subtitle || 'Spotify',
                  album: 'Spotify',
                  durationMs: entity.duration || 200_000,
                  artworkUrl: cover,
                  source: 'spotify',
                },
              ],
            });
          }
        }
      }
    }
  } catch {
    // Fall through to oEmbed single title
  }

  try {
    const oe = await fetch(
      `https://open.spotify.com/oembed?url=${encodeURIComponent(rawUrl)}`
    );
    if (oe.ok) {
      const data = (await oe.json()) as {
        title?: string;
        thumbnail_url?: string;
      };
      if (data.title) {
        return c.json({
          kind,
          collectionTitle: data.title,
          items: [
            {
              id: `sp_${spId}`,
              title: data.title,
              artist: 'Spotify',
              album: 'Spotify',
              durationMs: 210_000,
              artworkUrl: data.thumbnail_url || '',
              source: 'spotify',
            },
          ],
        });
      }
    }
  } catch {}

  return c.json({ error: 'Gagal memuat tautan Spotify', items: [] }, 502);
});

// 3. Dual-Stream Mapping & Synced LRC Cache (Neon Postgres)
musicRoutes.get('/cache', async (c) => {
  if (!c.env.DATABASE_URL) return c.json({ found: false });
  const title = (c.req.query('title') || '').trim();
  const artist = (c.req.query('artist') || '').trim();
  const key = (c.req.query('key') || normalizeTrackKey(title, artist)).trim();
  if (!key) return c.json({ found: false });

  try {
    const sql = neon(c.env.DATABASE_URL);
    const rows = await sql`
      SELECT track_key, title, artist, album, duration_ms, artwork_url,
             audio_video_id, mv_video_id, synced_lrc
      FROM music_stream_cache
      WHERE track_key = ${key}
      LIMIT 1
    `;
    if (rows.length === 0) return c.json({ found: false });
    return c.json({ found: true, entry: rows[0] });
  } catch {
    return c.json({ found: false });
  }
});

musicRoutes.post('/cache', async (c) => {
  if (!c.env.DATABASE_URL) return c.json({ saved: false }, 200);
  try {
    const body = (await c.req.json()) as {
      trackKey?: string;
      title?: string;
      artist?: string;
      album?: string;
      durationMs?: number;
      artworkUrl?: string;
      audioVideoId?: string;
      mvVideoId?: string;
      syncedLrc?: string;
    };
    const title = (body.title || '').trim();
    const artist = (body.artist || '').trim();
    const key = (body.trackKey || normalizeTrackKey(title, artist)).trim();
    if (!key || !title) return c.json({ saved: false }, 400);

    const sql = neon(c.env.DATABASE_URL);
    await sql`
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
      )
    `;
    await sql`
      INSERT INTO music_stream_cache (
        track_key, title, artist, album, duration_ms, artwork_url,
        audio_video_id, mv_video_id, synced_lrc, updated_at
      )
      VALUES (
        ${key},
        ${title},
        ${artist},
        ${body.album || ''},
        ${body.durationMs || 0},
        ${body.artworkUrl || ''},
        ${body.audioVideoId || ''},
        ${body.mvVideoId || ''},
        ${body.syncedLrc || ''},
        NOW()
      )
      ON CONFLICT (track_key) DO UPDATE SET
        audio_video_id = CASE
          WHEN EXCLUDED.audio_video_id <> '' THEN EXCLUDED.audio_video_id
          ELSE music_stream_cache.audio_video_id
        END,
        mv_video_id = CASE
          WHEN EXCLUDED.mv_video_id <> '' THEN EXCLUDED.mv_video_id
          ELSE music_stream_cache.mv_video_id
        END,
        synced_lrc = CASE
          WHEN EXCLUDED.synced_lrc <> '' THEN EXCLUDED.synced_lrc
          ELSE music_stream_cache.synced_lrc
        END,
        artwork_url = CASE
          WHEN EXCLUDED.artwork_url <> '' THEN EXCLUDED.artwork_url
          ELSE music_stream_cache.artwork_url
        END,
        updated_at = NOW()
    `;
    return c.json({ saved: true, trackKey: key });
  } catch (err) {
    return c.json({ saved: false, error: String(err) }, 500);
  }
});

// Proxy YouTube Data API v3 search so API key stays private in Cloudflare Worker
musicRoutes.get('/youtube/search', async (c) => {
  const q = (c.req.query('q') || '').trim();
  const limit = Math.min(Math.max(Number(c.req.query('limit') || 10), 1), 20);
  if (!q) {
    return c.json({ items: [] });
  }
  const apiKey = c.env.YOUTUBE_API_KEY;
  if (!apiKey) {
    return c.json(
      {
        items: [],
        configured: false,
        message: 'YOUTUBE_API_KEY belum dipasang di Cloudflare Worker.',
      },
      200
    );
  }
  try {
    const url = new URL('https://www.googleapis.com/youtube/v3/search');
    url.searchParams.set('part', 'snippet');
    url.searchParams.set('type', 'video');
    url.searchParams.set('videoCategoryId', '10'); // Music
    url.searchParams.set('maxResults', String(limit));
    url.searchParams.set('q', q);
    url.searchParams.set('key', apiKey);

    const res = await fetch(url.toString());
    if (!res.ok) {
      return c.json({ items: [], error: `YouTube API ${res.status}` }, 502);
    }
    const data = (await res.json()) as {
      items?: Array<{
        id?: { videoId?: string };
        snippet?: {
          title?: string;
          channelTitle?: string;
          thumbnails?: { high?: { url?: string }; medium?: { url?: string } };
        };
      }>;
    };
    const items = (data.items || [])
      .filter((it) => it.id?.videoId)
      .map((it) => ({
        videoId: it.id!.videoId!,
        title: it.snippet?.title || 'Video Musik',
        artist: it.snippet?.channelTitle || 'YouTube',
        artworkUrl:
          it.snippet?.thumbnails?.high?.url ||
          it.snippet?.thumbnails?.medium?.url ||
          '',
      }));
    return c.json({ configured: true, items });
  } catch (err) {
    return c.json({ items: [], error: String(err) }, 500);
  }
});

// List personal audio files stored in Cloudflare R2 bucket (SONARA_FILES)
musicRoutes.get('/r2/tracks', async (c) => {
  const bucket = c.env.SONARA_FILES;
  if (!bucket) {
    return c.json({
      configured: false,
      tracks: [],
      message: 'Binding R2 SONARA_FILES belum aktif di wrangler.toml.',
    });
  }
  const listed = await bucket.list({ prefix: 'music/', limit: 100 });
  const audioExt = /\.(mp3|flac|m4a|wav|ogg|aac)$/i;
  const tracks = listed.objects
    .filter((obj) => audioExt.test(obj.key))
    .map((obj) => {
      const fileName = obj.key.split('/').pop() || obj.key;
      const cleanTitle = fileName.replace(audioExt, '');
      return {
        key: obj.key,
        title: cleanTitle,
        sizeBytes: obj.size,
        uploaded: obj.uploaded.toISOString(),
        streamPath: `/api/music/r2/stream/${encodeURIComponent(obj.key)}`,
      };
    });
  return c.json({ configured: true, tracks });
});

// Stream personal audio file from Cloudflare R2 with HTTP Range support
musicRoutes.get('/r2/stream/:key{.+}', async (c) => {
  const bucket = c.env.SONARA_FILES;
  if (!bucket) {
    return c.json({ error: 'R2 bucket tidak tersedia' }, 503);
  }
  const key = decodeURIComponent(c.req.param('key'));
  const rangeHeader = c.req.header('range');
  const obj = await bucket.get(
    key,
    rangeHeader ? { range: c.req.raw.headers } : undefined
  );
  if (!obj) {
    return c.json({ error: 'File tidak ditemukan' }, 404);
  }
  const headers = new Headers();
  obj.writeHttpMetadata(headers);
  headers.set('etag', obj.httpEtag);
  headers.set('accept-ranges', 'bytes');
  if (!headers.has('content-type')) {
    headers.set('content-type', 'audio/mpeg');
  }
  return new Response(obj.body, {
    status: rangeHeader ? 206 : 200,
    headers,
  });
});
