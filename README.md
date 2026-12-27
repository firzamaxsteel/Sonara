# Sonara

Aplikasi lintas 4 OS (Android, Windows, macOS, iOS) yang menggabungkan **Ruang Belajar** pribadi dan **Pemutar Musik** bergaya Apple Music & Spotify.

## Fitur Utama
- **Beranda & Pemutar Musik**: Mode `Lagu | Video (MV)` di Now Playing, sheet `Info lagu & Kredit`, kecepatan putar `0.75x-2x`, lirik dengan `Vokal (Sing)` & `Terjemahan`, `Campur Lagu` (BPM, Camelot Key, overlap waveform, AutoMix), `Dengar Bersama` (QR Gabung Cepat + Izin Host), `Equalizer` (AutoEQ perangkat + Preamp), dan impor audio lokal (`MP3 / FLAC / M4A`).
- **Ruang Belajar Pribadi**: Folder Matkul/Mapel dengan 16 pertemuan otomatis, `Lanjutkan Belajar`, jadwal & upload foto KRS, `Focus Timer (Pomodoro)`, `Mode Baca` (`F`), sub-tab `Materi | Q&A | Drive` dengan Pin, Preset Audio per Matkul, dan layout 2 kolom di desktop.
- **Role Level Aplikasi (`owner`, `admin`, `user`)**: Dikunci lewat Clerk JWT & Neon Postgres `users.role`. `Panel Owner & Admin` (Tim & Admin, Pengumuman, Laporan) hanya tampil untuk `owner`/`admin`, sedangkan semua user mendapat akses penuh `Info & Pengumuman` dan `Laporkan masalah`.
- **9 Tema 60/30/10**: Termasuk 5 palet khas (`Noir Gold`, `Forest Cream`, `Midnight Navy` khusus Dark/AMOLED; `Cream Mocha`, `Ivory Burgundy` khusus Light) serta 4 tema netral semua mode.

## Menjalankan Proyek
1. Jalankan `backend/sql/001_init.sql` di Neon SQL Editor.
2. Deploy Cloudflare Worker dari folder `backend/` (`npm install && npx wrangler deploy`).
3. Jalankan `setup_platforms.sh` atau `setup_platforms.bat` di folder `app/`, lalu `flutter pub get && flutter run`.
