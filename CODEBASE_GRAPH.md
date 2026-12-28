# Peta Arsitektur Kode Sonara

## Flutter (`app/lib/`)
- `main.dart`: Entry point Riverpod & tema Sonara.
- `core/auth/role_guard.dart`: Model `UserRole` (`owner`, `admin`, `user`) dan `AuthSession`.
- `core/services/admin_provider.dart`: State manajemen Tim Admin, Pengumuman, dan Laporan pengguna.
- `core/services/audio_engine_service.dart`: Mesin audio `media_kit`, antrean, kecepatan putar, EQ, dan file lokal.
- `core/theme/sonara_tokens.dart` & `settings_provider.dart`: 9 palet 60/30/10 dan preferensi aplikasi.
- `core/layout/responsive_shell.dart`: Navigasi responsif (bottom bar ponsel & sidebar desktop).
- `features/music/music_screens.dart`: Beranda, Pustaka, Now Playing (`Lagu | Video`), dan Equalizer.
- `features/studio/studio_screen.dart`: `MixLabSheet` (Campur Lagu) dan `ListenTogetherSheet` (Dengar Bersama).
- `features/study/study_provider.dart` & `study_screen.dart`: Ruang Belajar, KRS, Pomodoro, Mode Baca, Q&A, Drive.
- `features/profile/profile_screen.dart`: Tab Kamu, pintasan Campur Lagu, Dengar Bersama, Pengumuman, dan Laporan.
- `features/settings/settings_screen.dart`: Pengaturan lengkap termasuk Panel Owner & Admin, Ruang Belajar, dan Data JSON.

## Backend (`backend/`)
- `sql/001_init.sql`: 12 tabel Neon Postgres termasuk `app_announcements`, `user_reports`, `session_qna`, `drive_links`, dan `focus_sessions`.
- `src/index.ts`: Hono router utama di Cloudflare Workers.
- `src/routes/study.ts`, `storage.ts`, `releases.ts`, `admin.ts`: API Ruang Belajar, R2 storage, rilis 4 OS, dan panel Owner/Admin.
