import { Hono } from 'hono';
import type { Bindings } from '../index';

export const musicRoutes = new Hono<{ Bindings: Bindings }>();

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
  const obj = await bucket.get(key, rangeHeader ? { range: c.req.raw.headers } : undefined);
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
