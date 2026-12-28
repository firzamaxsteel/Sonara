# Design System: Sonara v1.3 (Editorial Liquid Glass + 3D Spatial Stage)

Dokumen ini menjadi sumber kebenaran desain antarmuka untuk **Sonara** di Android, Windows, macOS, dan iOS agar seluruh layar Flutter (`ThemeData`) tetap tenang, hidup, dan memiliki identitas khas Sonara.

## 0. Design Contract & Liveliness Dials

- **Design Read**: Aplikasi musik, ruang belajar, dan perjalanan lintas-OS dengan bahasa visual *Editorial Liquid Glass* terinspirasi Apple Music iOS 27 dan ruang 3D Auvalys; dial **ENERGY 2 / RHYTHM 3 / MOTION 2**.
- **Alasan Keputusan Utama**:
  - *Palet & Ambient Glow*: Semburat cahaya atas dari warna sampul lagu aktif menghubungkan konten dengan kanvas tanpa membanjiri seluruh halaman dengan gradasi.
  - *Batas Kaca (Dose Cap)*: Efek `BackdropFilter` dikhususkan pada elemen mengambang (Dock navigasi bawah, Mini Player kapsul, Bar judul kompak saat digulir, dan Kartu Kaca pemutar) agar konten utama tetap tajam.
  - *Tipografi & Hirarki*: Judul layar besar (`32px`, `w800`, `-0.9` tracking) menyusut mulus menjadi bar kaca kompak saat digulir, sementara seluruh angka durasi, streak, SKS, dan kecepatan memakai `tabularFigures`.
  - *3 Mode Pemutar + Latar 3D (`Sonara3dPlayerBackdrop`)*: Mode **Tegak** (vertikal editorial), **Klasik** (horizontal 2 kolom), dan **Kartu Kaca** (spatial 3 kolom) berdiri di atas kanvas perspektif 3D berlapis (bola cahaya volumetrik, gelombang aurora 3D, dan sampul/piringan interaktif yang merespons sentuhan miring 3D serta berhenti otomatis saat `prefers-reduced-motion` aktif).
  - *Cangkang Pengaturan Dikunci*: Halaman `settings_screen.dart` dan komponen `auvalys_settings_widgets.dart` dipertahankan utuh tanpa perubahan.

## 1. Visual Theme & Atmosphere

- **Filosofi**: Minimalis, tenang, dan berorientasi konten (album art dan catatan belajar menjadi fokus utama, chrome aplikasi mundur ke belakang).
- **Struktur Terkunci (v1.1)**: Mempertahankan tata letak v1.1 sepenuhnya: Dynamic Island di bagian atas, kartu hero editorial, grid Putar Cepat 2x2, Mini Player mengambang, dan bilah navigasi bawah dengan lengkungan tengah (curved-notch dock) untuk 4 tab utama (**Beranda**, **Belajar**, **Pustaka**, **Kamu**) plus tombol **Cari** di tengah.
- **Latar Belakang Bawaan (Liquid Glass)**: Gradasi slate-lavender berasap yang halus (`#6E6C7B` ke `#3E3D4B`) dengan semburat warna dinamis (`--ambient-tint`, opacity 17%-19%) yang berubah pelan mengikuti sampul lagu yang sedang diputar.
- **Cangkang Pengaturan Berbeda (Obsidian Glass)**: Halaman Pengaturan memakai kanvas gelap obsidian-indigo pekat (`#171824` ke `#0B0C13`) dengan top bar sticky frosted, satu kolom pencarian di atas, label kategori huruf kapital, dan garis pemisah putih tipis (`rgba(255, 255, 255, 0.08)`).
- **Batas Penggunaan Kaca**: Efek `backdrop-filter` dipakai terkendali untuk permukaan mengambang utama (Mini Player, Dock navigasi bawah, Pengaturan, dan kartu pada mode Liquid Glass) disertai garis tepi cahaya atas `1px` (specular rim light) dan bottom fade mask agar teks tidak bertabrakan saat layar digulir.

## 2. Color Palette & Roles

### Mode Bawaan: Liquid Glass (Gelap)

- **Smoky Slate Canvas Top (`#6E6C7B`) ke Deep Slate Base (`#3E3D4B`)**: Latar belakang utama kanvas aplikasi.
- **Obsidian Settings Surface (`#171824` ke `#0B0C13`)**: Latar belakang khusus modal Pengaturan agar terpisah tegas dari layar pemutar utama.
- **Dynamic Ambient Tint (`rgba(245, 168, 92, 0.18)` / `rgba(104, 178, 224, 0.19)` / `rgba(232, 194, 138, 0.17)`)**: Semburat cahaya radial lembut di sudut kiri atas mengikuti sampul lagu aktif.
- **Frosted Charcoal Surface (`rgba(28, 28, 36, 0.44)`)**: Permukaan kartu standar dengan blur `26px` dan saturasi `165%`.
- **Deep Floating Glass (`rgba(24, 24, 34, 0.78)`)**: Permukaan Mini Player mengambang dengan blur `32px`, tint adaptif sampul lagu, dan garis progres `2.5px` di tepi bawah.
- **Soft Frosted Pill (`rgba(255, 255, 255, 0.11)`)**: Permukaan elemen sekunder, pill filter tidak aktif, dan input pencarian.
- **Lavender Ice Accent (`#E4DCFF`) dengan Ink Gelap (`#191824`)**: Aksen utama untuk pill aktif, tombol aksi primer, dan indikator pilihan.
- **Pure Snow Primary Ink (`#F7F7FB`)**: Teks judul dan konten utama.
- **Silver Mist Secondary Ink (`#D9D8E5`)**: Teks pendukung, nama artis, dan label filter tidak aktif dengan kontras terjaga.
- **Specular Hairline (`rgba(255, 255, 255, 0.22)`)**: Garis tepi atas `1px` untuk memberi kesan kedalaman kaca fisik.

### Mode Alternatif Tersedia (9 Preset v1.1)

Seluruh 9 preset warna v1.1 tetap dipertahankan di pengaturan tema: **Netral** (Terang `#F2F3F7` / Gelap `#0E1015` / AMOLED `#000000`, aksen Apple Crimson `#FA2D48`), **Warm Paper**, **Calm Tide**, **Fresh Mint**, **Noir Gold**, **Cream Mocha**, **Forest Cream**, **Midnight Navy**, dan **Ivory Burgundy**.

## 3. Typography Rules

- **Display & Headings**: `SF Pro Display`, `-apple-system`, `Inter`, `system-ui` dengan letter-spacing rapat (`-0.025em`), `text-wrap: balance`, dan bobot tegas (`800` / `FontWeight.w800` untuk judul layar & section, `900` / `FontWeight.w900` untuk display hero).
- **Body & Controls**: `SF Pro Text`, `Inter` berukuran `12px-14px` dengan `text-wrap: pretty` pada paragraf dan bobot naik satu tingkat agar terbaca tegas di atas kaca gelap: `500` (`w500`) untuk body dasar, `600` (`w600`) untuk label sekunder & mono, dan `700` (`w700`) untuk judul kartu, tombol, serta pill.
- **Numeric & Timers**: Selalu gunakan `font-variant-numeric: tabular-nums` (`FontFeature.tabularFigures()` di Flutter) untuk durasi lagu, timer fokus, persentase absensi 75%, ukuran `dp` Kapsul, dan simulasi IPK agar angka tidak bergeser saat berubah.

## 4. Component Stylings & Accessibility

- **Buttons & Pills**: Pill filter dan CTA utama berbentuk kapsul penuh (`9999px`). Tombol sekunder menggunakan sudut membulat lembut (`12px-16px`). Saat ditekan, skala turun ke `0.97` dalam `80ms`. Semua elemen aktif memiliki `cursor: pointer` dan `touch-action: manipulation`; elemen nonaktif memakai `cursor: not-allowed` dengan opacity `0.48`.
- **Focus Indicator**: Semua tombol, input, select, dan slider wajib menampilkan cincin `:focus-visible` (`2px solid var(--accent)`, offset `2px`; pada Obsidian Settings memakai `rgba(228, 220, 255, 0.88)`).
- **Cards & Containers**: Kartu standar bersudut `16px-22px`, kartu hero editorial `24px-26px`, dilengkapi garis tepi `1px`, `min-width: 0` untuk mencegah teks meluber, dan bayangan halus tanpa kotak bersarang berlebihan.
- **Floating Mini Player, Dynamic Island & Dock**: Dipisahkan dari konten di belakangnya oleh bottom fade mask (`height: 158px`), permukaan kaca adaptif, dan equalizer hidup (`Batang`, `Gelombang`, `Titik`) yang aktif saat lagu diputar serta berhenti saat dijeda.
- **Sliders & Forms**: Track membulat `6px` dengan thumb kapsul putih `24x16px` yang membesar halus saat hover/drag (`scale(1.08)`/`scale(1.14)`), seragam di Chromium/Safari dan Firefox.

## 5. Layout Principles & Motion Tokens

### Prinsip Tata Letak & Ergonomi Mobile

- **HP (Mobile-first)**: Padding horizontal `16px`, jarak antar bagian `20px`, `overflow-x: clip` pada frame utama agar nol scroll horizontal, `overscroll-behavior: contain` pada kontainer gulir, dan ruang aman bawah `148px` (`scroll-padding-bottom`) agar kartu terakhir tidak tertutup Mini Player dan navigasi bawah.
- **Desktop (Windows/macOS)**: Sidebar navigasi tetap di kiri, kanvas konten utama di tengah dengan lebar nyaman, dan Mini Player sejajar di bagian bawah area konten.

### Skala Token Animasi (CSS & Pemetaan Flutter)

| Peran Gerakan | Token CSS | Nilai | Pemetaan Flutter |
| --- | --- | --- | --- |
| Stagger item | `--duration-stagger` | `40ms` | `Duration(milliseconds: 40)` |
| Tekan tombol / mikro | `--duration-micro` | `80ms` | `Duration(milliseconds: 80)` |
| Tutup modal / dialog (asimetri cepat) | `--duration-quick` | `150ms` | `Duration(milliseconds: 150)` |
| Buka modal / pindah tab / geser nav | `--duration-fast` | `250ms` | `Duration(milliseconds: 250)` |
| Buka Now Playing penuh | `--duration-slow` | `400ms` | `Duration(milliseconds: 400)` |
| Kurva utama (buka/tutup/tab) | `--ease-smooth-out` | `cubic-bezier(0.22, 1, 0.36, 1)` | `Cubic(0.22, 1.0, 0.36, 1.0)` |
| Kurva pegas (orb aktif / tombol suka) | `--ease-bounce` | `cubic-bezier(0.34, 1.36, 0.64, 1)` | `Cubic(0.34, 1.36, 0.64, 1.0)` |

- **Aturan Wajib**: Penutupan modal (`150ms`) selalu lebih cepat daripada pembukaan (`250ms-400ms`). Jangan memakai `transition: all`; sebutkan properti spesifik (`transform`, `opacity`, `background-color`, `border-color`, `box-shadow`) dan selalu hormati `prefers-reduced-motion` (`MediaQuery.disableAnimationsOf(context)` di Flutter) termasuk menghentikan animasi equalizer dan vinyl.
