# Design System: Sonara v1.3 (Apple Music OS UI: iOS 28 & macOS Tahoe + Auvalys Settings)

Dokumen ini menjadi sumber kebenaran desain antarmuka untuk **Sonara v1.3** di Android, iOS, Windows, dan macOS agar seluruh layar Flutter (`ThemeData`) konsisten, tenang, fungsional, dan bebas data dummy.

## 1. Design Read & Liveliness Dials (Antislop R-31 & R-37)

- **Design Read**: Aplikasi musik, ruang belajar, dan navigasi RideCheck lintas-OS dengan bahasa visual sistem operasi Apple (*iOS 28 Liquid Glass* di ponsel, *macOS Tahoe Apple Music* di desktop) yang dipadukan dengan arsitektur kartu pengaturan *Auvalys*; dial **ENERGY 2 / RHYTHM 3 / MOTION 2**.
- **Palet Netral Bersih + Aksen Apple Crimson (`#FA2D48`)**: Memusatkan fokus pada warna sampul album aktif sekaligus menjaga kontras WCAG AA (`>= 4.5:1` teks normal) di mode Terang, Gelap, dan AMOLED.
- **Batas Kaca Ketat (Dose Cap R-10)**: Efek `BackdropFilter` hanya dipakai pada permukaan navigasi mengambang (Mini Player + Dock kapsul + tombol Cari bulat di ponsel; Sidebar + Laci Inspektor + Floating Control Bar di desktop) agar daftar lagu utama tetap tajam.
- **Tipografi Geometris Rapat (`tabularFigures`)**: Seluruh angka durasi, kecepatan km/j, ukuran MB, dan hitung mundur memakai angka tabular agar tidak bergeser saat berubah tiap detik.
- **Variasi Radius Berjenjang (R-11)**: Kapsul penuh (`999px`) untuk dock dan chip filter aktif, sudut sedang (`20px-24px`) untuk kartu kelompok dan dialog, serta sudut rapat (`10px-12px`) untuk sampul baris daftar.
- **Nol Data Dummy (R-17, R-27, R-38)**: Seluruh pustaka, playlist, statistik menit, ruang Dengar Bersama, laporan admin, garasi, dan GPS dimulai kosong (`0`) dengan *empty state* jujur dan tombol aksi langsung.

## 2. Arsitektur OS Shell (Pendekatan A Terpadu)

- **Mobile (iOS 28 Liquid Glass)**:
  - Kapsul kaca bawah berisi 5 tab inti (**Beranda**, **Belajar**, **Peta**, **Pustaka**, **Kamu**) didampingi **tombol bulat kaca Cari** terpisah di kanan.
  - Mendukung `collapseBarOnScroll` saat daftar digulir ke bawah dan Mini Player mengambang `8 dp` di atas bilah tab.
  - 3 Mode Now Playing: **Tegak**, **Klasik**, dan **Kartu Kaca** lengkap dengan banner status audio jujur, badge codec nyata, dan aksi **Cari Ulang Lirik / Impor .LRC Lokal**.
- **Desktop (macOS Tahoe Apple Music)**:
  - Bilah samping kaca transparan di kiri, kanvas utama rapi di tengah, **Laci Inspektor Kanan (`320 px`)** yang dapat dibuka/tutup (`Lirik`, `Berikutnya`, `Riwayat`, tutup cepat dengan `Escape`), dan **Floating Control Bar** kapsul kaca di bawah (`maxWidth: 920 px`) beserta pintasan `Ctrl+K` / `Cmd+K`.
- **Pengaturan Auvalys Tersambung 100%**:
  - **Asal Musik** memakai lembar **Impor / Sinkron** nyata untuk tautan YouTube Music dan Spotify.
  - **Data & Penyimpanan** membaca ukuran byte asli dari disk (`downloads/`, `audio_cache/`, `image_cache/`) dan mendukung penghapusan nyata serta cadangan/pemulihan JSON lewat `SonaraVault`.
  - **Performa** dimulai dari `'Belum dites'` dan mencatat hasil waktu uji nyata.
- **Peta Layar Penuh & Keselamatan RideCheck**:
  - Tile tajam **CartoDB Dark Matter**, **CartoDB Voyager**, dan **Esri World Imagery** dengan rute OSRM `steps=true`, TTS bahasa Indonesia berbasis GPS langsung, auto-reroute `> 65 m`, dan pemantau keselamatan RideCheck (`Saya Aman`, `Bagikan Lokasi`, `Darurat 112`, dan `Uji Keselamatan`).
