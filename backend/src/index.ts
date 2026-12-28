import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { studyRoutes } from './routes/study';
import { storageRoutes } from './routes/storage';
import { releaseRoutes } from './routes/releases';
import { adminRoutes } from './routes/admin';
import { mapsRoutes } from './routes/maps';
import { musicRoutes } from './routes/music';
import { roomsRoutes } from './routes/rooms';
import { authRoutes } from './routes/auth';

export type Bindings = {
  DATABASE_URL: string;
  CLERK_SECRET_KEY?: string;
  AUTH_JWT_SECRET?: string;
  OWNER_EMAIL?: string;
  RESEND_API_KEY?: string;
  YOUTUBE_API_KEY?: string;
  SPOTIFY_CLIENT_ID?: string;
  SPOTIFY_CLIENT_SECRET?: string;
  SONARA_FILES?: R2Bucket;
};

const app = new Hono<{ Bindings: Bindings }>();

app.use('*', cors());

app.get('/health', (c) =>
  c.json({ status: 'ok', app: 'Sonara API', version: '1.3.0' })
);

app.route('/api/study', studyRoutes);
app.route('/api/storage', storageRoutes);
app.route('/api/releases', releaseRoutes);
app.route('/api/maps', mapsRoutes);
app.route('/api/music', musicRoutes);
app.route('/api/rooms', roomsRoutes);
app.route('/api/auth', authRoutes);
app.route('/api', adminRoutes);

export default app;
