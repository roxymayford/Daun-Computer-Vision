# Peta Jalan Pengembangan: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Pemetaan milestone dan tugas terstruktur pengembangan aplikasi Tomasick |
| Status | Final |
| Versi | 1.2 (9 Desember 2026) |
| Dokumen Terkait | Seluruh dokumen spesifikasi di folder `docs/` |

Penanda status tugas: `[ ]` belum dikerjakan, `[~]` sedang berjalan, `[x]` selesai dan lolos pengujian.

```mermaid
flowchart LR
  M1[M1 Live MVP] --> M2[M2 Hasil & Info]
  M2 --> M3[M3 Ketidakpastian & Panduan]
  M2 --> M4[M4 Riwayat Lokal]
  M4 --> M5[M5 Koreksi & Ekspor]
  M5 --> M6[M6 Dashboard & Ikon]
  M6 --> M7[M7 Tes & Rilis]
  M3 --> M7
```

## M1: Live MVP

| Task | Deskripsi | Kebutuhan | Bergantung Pada |
| :--- | :--- | :--- | :--- |
| [x] `T1.1` | Inisialisasi proyek Flutter (`id.citradigital.tomasick`), `minSdk 24`, `flutter_lints`, struktur berbasis fitur sesuai arsitektur | `NFR04` | Tidak ada |
| [x] `T1.2` | Salin `best.tflite` dan `labels.txt` ke `assets/models/`, buat `assets/config/app_config.json`, loader konfigurasi, dan uji `TC23` | `NFR10` | `T1.1` |
| [x] `T1.3` | Tambahkan `ultralytics_yolo` dan verifikasi shape tensor input, output, serta skala koordinat | `ML` | `T1.2` |
| [x] `T1.4` | Siapkan navigasi `go_router`, berkas lokalisasi ARB bahasa Indonesia, dan uji `TC01` | `FR01`, `FR23`, `NFR06` | `T1.1` |
| [x] `T1.5` | Implementasi permintaan izin kamera beserta tampilan state ditolak `SCR08` | `FR22`, `NFR02` | `T1.4` |
| [x] `T1.6` | Bangun layar `SCR02` (`YOLOView` langsung, kotak deteksi, label Indonesia, dan nilai confidence) | `FR02` | `T1.3`, `T1.5` |
| [x] `T1.7` | Terapkan pembatasan `10 FPS` dan `ScanLifecycleController` untuk melepas kamera saat berpindah layar | `FR03`, `NFR11` | `T1.6` |
| [x] `T1.8` | Atur izin manifest rilis dan bangun workflow CI `.github/workflows/build-apk.yml` untuk build APK universal | `NFR01` | `T1.1` |

Target selesai `M1`: pemindaian langsung berjalan stabil, kamera berhenti saat berpindah tab, dan `TC01` sampai `TC04` serta `TC23` terpenuhi.

## M2: Hasil Foto Diam & Info Penyakit

| Task | Deskripsi | Kebutuhan | Bergantung Pada |
| :--- | :--- | :--- | :--- |
| [x] `T2.1` | Bangun entitas domain `Detection`, `ConfidenceTier`, `ScanSummary`, `ResultSummarizer`, dan uji `TC09` sampai `TC12` | `FR08`, `FR09`, `FR10` | `M1` |
| [x] `T2.2` | Implementasi `DetectorRepository.detectImage` melalui `YOLO.predict` beserta pemetaan koordinat ke foto asli | `FR05`, `FR06` | `T2.1` |
| [x] `T2.3` | Implementasi tombol tangkap foto penuh dari layar kamera `SCR02` (`ADR03`) | `FR05` | `T2.2` |
| [x] `T2.4` | Integrasi pemilihan foto galeri via `image_picker` tanpa izin baca penyimpanan (`ADR10`) | `FR06` | `T2.2` |
| [x] `T2.5` | Bangun layar Hasil `SCR04` dengan seluruh kotak deteksi dan 5 state hasil (`TC08`, `TC13`) | `FR07`, `FR10`, `FR11` | `T2.3` |
| [x] `T2.6` | Susun `assets/data/diseases.json`, bangun `DiseaseRepository`, dan verifikasi `TC15` | `FR13` | `T2.1` |
| [x] `T2.7` | Bangun layar Detail Penyakit `SCR05` beserta navigasi dari layar hasil (`TC14`) | `FR12` | `T2.5`, `T2.6` |
| [x] `T2.8` | Bangun tab Ensiklopedia `SCR09` untuk 10 kelas kondisi daun tomat (`TC27`) | `FR21` | `T2.7` |

Target selesai `M2`: alur tangkap foto atau galeri menuju layar hasil dan info penyakit berjalan penuh.

## M3: Stabilisasi Live & Panduan Foto

| Task | Deskripsi | Kebutuhan | Bergantung Pada |
| :--- | :--- | :--- | :--- |
| [x] `T3.1` | Implementasi `LiveStabilizer` dan panel ringkas kelas dominan di layar kamera (`TC05`) | `FR04` | `M2` |
| [x] `T3.2` | Tambahkan overlay bingkai panduan dan bottom sheet Tips Foto `SCR03` (`TC17`) | `FR15` | `M1` |
| [x] `T3.3` | Bangun layar Onboarding `SCR01`, disclaimer, flag `onboarding_done`, dan pengalihan rute awal (`TC16`) | `FR14` | `T1.4` |

Target selesai `M3`: pengujian `TC05`, `TC16`, dan `TC17` lulus.

## M4: Riwayat Pemindaian Lokal

| Task | Deskripsi | Kebutuhan | Bergantung Pada |
| :--- | :--- | :--- | :--- |
| [x] `T4.1` | Bangun database SQLite Drift v1 (`scans`, `detections`, `feedback`), indeks, dan snapshot skema | Tidak ada | `M2` |
| [x] `T4.2` | Implementasi `ImageStore` di isolate (kompresi maks `1280 px` JPEG `85`, thumbnail `256 px`, hapus yatim) | `NFR08`, `NFR09` | `T4.1` |
| [x] `T4.3` | Simpan otomatis hasil Yakin dan Kurang yakin ke riwayat lokal (`TC06`, `TC13`) | `FR16` | `T4.2` |
| [x] `T4.4` | Bangun layar Riwayat `SCR06` (daftar kartu, filter kelas, total ukuran, galeri foto, kalender, state kosong) | `FR17`, `FR18` | `T4.3` |
| [x] `T4.5` | Bangun Detail Riwayat `SCR06a` dan dialog konfirmasi hapus satuan maupun hapus semua (`TC19`) | `FR17`, `FR18` | `T4.4` |

Target selesai `M4`: seluruh operasi simpan, filter, dan hapus riwayat teruji.

## M5: Koreksi Hasil & Ekspor ZIP

| Task | Deskripsi | Kebutuhan | Bergantung Pada |
| :--- | :--- | :--- | :--- |
| [x] `T5.1` | Bangun lembar koreksi `SCR07` dari layar Hasil dan Detail Riwayat beserta badge `Dikoreksi` (`TC20`) | `FR19` | `M4` |
| [x] `T5.2` | Implementasi `SCR10` pengemasan ZIP (`archive` di isolate) dan bagikan via share sheet (`TC26`) | `FR20` | `T5.1` |
| [x] `T5.3` | Bangun layar Tentang `SCR11` memuat versi aplikasi, model, pembuat, disclaimer, lisensi, dataset, dan EDA (`TC28`) | `FR24` | `M1` |

Target selesai `M5`: pengujian `TC20`, `TC26`, dan `TC28` lulus.

## M6: Dashboard Beranda, Ikon, Pengingat & Cuaca

| Task | Deskripsi | Kebutuhan | Bergantung Pada |
| :--- | :--- | :--- | :--- |
| [x] `T6.0` | Mutakhirkan seluruh dokumen spesifikasi (`PRD`, `ROADMAP`, `DESIGN`, `DATA-MODEL`, `USER-FLOWS`, `ARCHITECTURE`, `TECH-DECISIONS`, `TESTING`) untuk `M6` | `NFR01`, `NFR02` | `M5` |
| [x] `T6.1` | Pasang ikon aplikasi adaptive serta monochrome (`flutter_launcher_icons`) dengan label peluncur `Tomasick` | `FR32` | `T6.0` |
| [x] `T6.2` | Perbarui navigasi menjadi 5 cabang (`Beranda`, `Riwayat`, `Scan`, `Ensiklopedia`, `Tentang`) dengan rute awal `/home` | `FR01`, `FR23`, `FR24` | `T6.0` |
| [x] `T6.3` | Migrasi Drift v1 ke v2 (`handled_at`, `location_id`, `locations`, `reminders`) serta uji migrasi `TC33` | `FR26`, `FR29`, `FR30`, `TC33` | `T6.0` |
| [x] `T6.4` | Bangun logika domain Dashboard (`DashboardSummary`, `ScanSeverity`, `DailyTrend`, `DailyTip`, `tips.json`) | `FR25` sampai `FR28` | `T6.3` |
| [x] `T6.5` | Bangun antarmuka Bento Beranda (`SCR12`): donut `fl_chart`, scan terakhir, perlu perhatian, penyakit tersering, aksi cepat | `FR25`, `FR26` | `T6.2`, `T6.4` |
| [x] `T6.6` | Tambahkan aksi tandai sudah ditangani dan sinkronisasi status di Detail Riwayat `SCR06a` | `FR26` | `T6.3`, `T6.5` |
| [x] `T6.7` | Bangun grafik batang Tren 7 Hari (`fl_chart`) dan kartu Tips Hari Ini | `FR27`, `FR28` | `T6.5` |
| [x] `T6.8` | Implementasi `LocationRepository`, `LocationPickerSheet`, dan strip filter lokasi di Beranda serta Riwayat | `FR29` | `T6.3`, `T6.5` |
| [x] `T6.9` | Implementasi pengingat lokal (`flutter_local_notifications` inexact dan boot receiver) beserta sorotan di Beranda | `FR30`, `NFR02` | `T6.3`, `T6.5` |
| [x] `T6.10` | Implementasi kartu risiko cuaca opsional (`OpenMeteo`, lokasi kasar `geolocator`, pilih kota manual, cache 2 jam) | `FR31`, `NFR01`, `NFR02`, `NFR09` | `T6.2` |

Target selesai `M6`: seluruh pengujian `TC29` sampai `TC40` lulus serta seluruh desain visual diselaraskan dengan palet 3 warna dan font `Helvetica` hingga rilis `v1.2.1+build21`.

## M7: Kalibrasi Lapangan & Rilis Final

| Task | Deskripsi | Bergantung Pada |
| :--- | :--- | :--- |
| [ ] `T7.1` | Pengumpulan dan pelabelan mandiri 50 sampai 100 foto daun tomat di lahan sebagai set uji independen | Tidak ada (dapat berjalan paralel) |
| [ ] `T7.2` | Eksekusi integration test paritas 20 foto acuan (`TCM3`) di perangkat Android | `M2` |
| [ ] `T7.3` | Evaluasi kualitas set lapangan dan kalibrasi ambang `app_config.json` (`TCM4`, `TCM5`, `TCM6`) | `T7.1`, `M3` |
| [ ] `T7.4` | Pengukuran performa langsung di perangkat uji Poco M5 (`TCP1` sampai `TCP7`) dan pengisian hasil latensi nyata | `M6` |
| [ ] `T7.5` | Pengujian variasi kondisi cahaya, sudut potret, rotasi layar, dan mode pesawat (`TC22`, `TC25`) | `M6` |
| [ ] `T7.6` | Tinjauan akhir mandiri atas bahasa antarmuka, konten `diseases.json`, `tips.json`, validasi ambang cuaca, dan rujukan | `T2.6`, `T6.10` |
| [ ] `T7.7` | Penyelesaian seluruh daftar periksa rilis akhir pada perangkat uji | Seluruh tugas |

## Backlog Pengembangan Lanjutan

| Rencana Pengembangan | Catatan |
| :--- | :--- |
| Penguatan kelas negatif daun non tomat | Pelatihan ulang memakai foto koreksi `not_tomato` dari pengguna |
| Pelatihan ulang berbasis umpan balik kebun | Memanfaatkan bundel ekspor ZIP `feedback.json` |
| Segmentasi kontur lesi daun | Anotasi poligon dengan model varian segmentasi |
| Dukungan bahasa Inggris | Penambahan berkas `app_en.arb` |
| Distribusi Play Store / split ABI | Pengemasan Android App Bundle apabila dipublikasikan ke toko aplikasi |

## Pemetaan Kebutuhan Must ke Tugas

| Kebutuhan | Tugas Terkait | Kebutuhan | Tugas Terkait |
| :--- | :--- | :--- | :--- |
| `FR01` | `T1.4`, `T6.2` | `FR13` | `T2.6` |
| `FR02` | `T1.6` | `FR14` | `T3.3` |
| `FR03` | `T1.7` | `FR15` | `T3.2` |
| `FR04` | `T3.1` | `FR16` | `T4.3` |
| `FR05` | `T2.2`, `T2.3` | `FR17` | `T4.4`, `T4.5` |
| `FR06` | `T2.2`, `T2.4` | `FR18` | `T4.4`, `T4.5` |
| `FR07` | `T2.5` | `FR19` | `T5.1` |
| `FR08` | `T2.1` | `FR22` | `T1.5` |
| `FR09` | `T2.1` | `FR23` | `T1.4`, `T6.2` |
| `FR10` | `T2.1`, `T2.5` | `FR25` | `T6.4`, `T6.5` |
| `FR11` | `T2.5` | `FR26` | `T6.3`, `T6.5`, `T6.6` |
| `FR12` | `T2.7` | `FR32` | `T6.1` |
