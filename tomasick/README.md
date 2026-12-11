# Tomasick

Aplikasi Android berbasis **Flutter** untuk deteksi penyakit daun tomat secara langsung di perangkat dan **utama offline**, menjalankan model **Ultralytics YOLO26n** (`best.tflite`, format LiteRT `w8a32`, ukuran `2.69 MB`) untuk 10 kelas kondisi daun tomat.

## Identitas Pembuat

| Keterangan | Detail |
| :--- | :--- |
| Nama | **Raihan Shandi Adrida Meilano** |
| NIM | `241011401315` |
| Kelas | `05TPLP023` |
| ID Paket | `id.citradigital.tomasick` |
| Rilis APK Resmi | [Tomasick v1.1.8 (Build 18)](https://github.com/roxymayford/Daun-Computer-Vision/releases/tag/v1.1.8) (APK Universal ARM32 & ARM64, `67.6 MiB`, [Unduh Langsung APK](https://github.com/roxymayford/Daun-Computer-Vision/releases/download/v1.1.8/tomasick_v1.1.8_build18.apk)) |

## Ringkasan Fitur

* **Pemindaian Langsung & Foto Diam (`SCR02`, `SCR04`):** Deteksi kamera langsung maksimal 10 FPS menggunakan plugin `ultralytics_yolo`, pengambilan foto penuh, serta pemilihan gambar dari galeri tanpa izin baca penyimpanan.
* **Penanganan Ketidakpastian Tiga Tingkat:** Mengklasifikasikan hasil menjadi **Yakin** (`>= 0.65`), **Kurang yakin** (`0.35` sampai di bawah `0.65`), dan **Tidak terdeteksi** (`< 0.35`) sesuai konfigurasi di `assets/config/app_config.json`.
* **Dashboard Beranda (`SCR12`):** Ringkasan donat kesehatan tanaman, pemindaian terakhir, daftar prioritas penanganan, tren 7 hari, penyakit tersering, tips harian, dan aksi cepat.
* **Riwayat Lokal & Tag Lokasi (`SCR06`, `SCR06a`):** Penyimpanan SQLite via Drift v2 (`tomasick.sqlite`), kompresi gambar lokal, filter kelas, serta pengelompokan per bedeng atau pot tanaman.
* **Ensiklopedia & Panduan Penanganan (`SCR05`, `SCR09`):** Informasi lengkap gejala, penyebab, penanganan, pencegahan, dan kapan harus menghubungi penyuluh untuk 10 kondisi daun tomat dari `assets/data/diseases.json`.
* **Koreksi Pengguna & Ekspor ZIP (`SCR07`, `SCR10`):** Koreksi label salah dan ekspor bundel ZIP (`feedback.json` dan foto) untuk evaluasi ulang model.
* **Pengingat & Cuaca Opsional:** Notifikasi lokal tindak lanjut (`1`, `3`, atau `7` hari) dan kartu perkiraan risiko cuaca `OpenMeteo` saat perangkat terhubung ke internet.

## Struktur Modul (`lib/`)

```text
lib/
├── main.dart                    # Inisialisasi ProviderScope dan aplikasi utama
├── app/                         # Konfigurasi go_router, NavBranch, dan lokalisasi ARB
├── core/
│   ├── config/                  # Loader app_config.json dan info versi aplikasi
│   ├── db/                      # Database SQLite Drift v2, DAO, dan migrasi skema
│   ├── detection/               # Entitas Detection, ResultSummarizer, dan ConfidenceTier
│   ├── errors/                  # Tipe Failure dan wrapper Result
│   ├── logging/                 # Logger aplikasi lokal
│   ├── storage/                 # Kompresi foto, pembuatan thumbnail, dan pembersihan berkas
│   ├── theme/                   # Token warna terang (lime, tomat, amber) dan font Plus Jakarta Sans
│   └── widgets/                 # Komponen UI bersama dan navigasi mengambang
└── features/
    ├── about/                   # SCR11 Tentang aplikasi, pembuat, dan ringkasan EDA
    ├── dashboard/               # SCR12 Beranda ringkasan kebun dan grafik tren
    ├── disease_info/            # SCR05 Detail penyakit dan SCR09 Ensiklopedia
    ├── feedback/                # SCR07 Koreksi hasil dan SCR10 Ekspor ZIP
    ├── history/                 # SCR06 Daftar riwayat dan SCR06a Detail riwayat
    ├── intro/                   # Animasi pembuka saat aplikasi dijalankan
    ├── locations/               # Pengelolaan tag lokasi atau bedeng kebun
    ├── onboarding/              # SCR01 Panduan awal dan izin kamera
    ├── reminders/               # Penjadwal notifikasi tindak lanjut lokal
    ├── result/                  # SCR04 Analisis foto diam dan ringkasan hasil
    ├── scan/                    # SCR02 Kamera langsung, SCR03 Tips foto, SCR08 Izin ditolak
    └── weather/                 # Kartu perkiraan risiko cuaca opsional via OpenMeteo
```

## Perintah Pengembangan Lokal

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
dart format --output=none --set-exit-if-changed .
DART_VM_OPTIONS="--old_gen_heap_size=768" flutter analyze
DART_VM_OPTIONS="--old_gen_heap_size=768" flutter test -j 1
```

## Dokumentasi Lengkap

Seluruh dokumen perancangan tersedia di folder [Dokumentasi Aplikasi](docs/PRD.md) dan ringkasan utama proyek di [README Monorepo](../README.md).
