<div align="center">

<img src="tomasick/docs/assets/playstore_512.png" width="112" alt="Ikon Aplikasi Tomasick" />

# Tomasick & YOLO26n

**Sistem deteksi penyakit daun tomat langsung di perangkat Android menggunakan Ultralytics YOLO26n dan Flutter**

<p>
  <a href="https://github.com/roxymayford/Daun-Computer-Vision/releases/tag/v1.1.8">
    <img src="https://img.shields.io/badge/Rilis_APK-v1.1.8_(Build_18)-FF3D8B?style=for-the-badge&logo=android&logoColor=white" alt="Unduh APK Tomasick v1.1.8 Build 18" />
  </a>
  <img src="https://img.shields.io/badge/Flutter-3.50.1-02569B?style=for-the-badge&logo=flutter&logoColor=white" alt="Flutter 3.50.1" />
  <img src="https://img.shields.io/badge/Model-Ultralytics_YOLO26n-0066FF?style=for-the-badge" alt="Ultralytics YOLO26n" />
  <img src="https://img.shields.io/badge/LiteRT_w8a32-2.69_MB-1E1E1C?style=for-the-badge" alt="LiteRT 2.69 MB" />
  <img src="https://img.shields.io/badge/mAP50_Test-95.26%25-3DDC84?style=for-the-badge" alt="mAP50 95.26%" />
  <img src="https://img.shields.io/badge/Android-API_24%2B-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Android API 24+" />
  <img src="https://img.shields.io/badge/Lisensi-AGPL_3.0-D8CBB3?style=for-the-badge" alt="Lisensi AGPL 3.0" />
</p>

<p>
  <a href="https://github.com/roxymayford/Daun-Computer-Vision/releases/tag/v1.1.8"><b>Unduh APK v1.1.8</b></a>
  &nbsp;&bull;&nbsp;
  <a href="#identitas-pembuat">Identitas</a>
  &nbsp;&bull;&nbsp;
  <a href="#fitur-utama">Fitur</a>
  &nbsp;&bull;&nbsp;
  <a href="#hasil-pelatihan-dan-evaluasi-model">Hasil Model</a>
  &nbsp;&bull;&nbsp;
  <a href="#hasil-rilis-aplikasi-android">Hasil Aplikasi</a>
  &nbsp;&bull;&nbsp;
  <a href="#arsitektur-dan-struktur-repository">Arsitektur</a>
  &nbsp;&bull;&nbsp;
  <a href="#indeks-dokumentasi">Dokumentasi</a>
</p>

</div>

**Daun Computer Vision** adalah monorepo tugas mata kuliah Citra Digital yang menggabungkan pipeline pelatihan deteksi objek **Ultralytics YOLO26n** hingga export **LiteRT** dengan aplikasi Android **Tomasick** berbasis **Flutter**. Seluruh proses deteksi berjalan langsung di ponsel secara offline tanpa memerlukan server cloud, dilengkapi panduan penanganan, riwayat lokal, dan pemantauan kondisi kebun.

## Identitas Pembuat

| Keterangan | Detail |
| :--- | :--- |
| Nama | **Raihan Shandi Adrida Meilano** |
| NIM | `241011401315` |
| Kelas | `05TPLP023` |
| Mata Kuliah | Citra Digital |
| Nama Aplikasi | Tomasick (`id.citradigital.tomasick`) |
| Rilis APK Resmi | [Tomasick v1.1.8 (Build 18)](https://github.com/roxymayford/Daun-Computer-Vision/releases/tag/v1.1.8) (APK Universal ARM32 & ARM64, `67.6 MiB`) |

## Fitur Utama

Monorepo ini terbagi menjadi dua modul terpadu: pipeline pembelajaran mesin (`ml/`) dan aplikasi mobile (`tomasick/`).

* **Deteksi Kamera Langsung & Foto Diam:** Mendukung pemindaian kamera secara langsung dengan batasan maksimal 10 FPS serta analisis gambar resolusi penuh dari tangkapan kamera atau galeri tanpa izin penyimpanan eksternal.
* **Klasifikasi 10 Kondisi Daun Tomat:** Mengenali 9 jenis penyakit atau hama dan 1 kelas sehat (`bacterial_spot`, `early_blight`, `healthy`, `late_blight`, `leaf_mold`, `mosaic_virus`, `septoria_spot`, `spotted_spider_mites`, `target_spot`, `yellow_leaf_curl`).
* **Penanganan Ketidakpastian Tiga Tingkat:** Mengelompokkan hasil menjadi **Yakin** (`>= 0.65`), **Kurang yakin** (`0.35` sampai di bawah `0.65` dengan maksimal 2 kandidat), dan **Tidak terdeteksi** (`< 0.35`), serta memprioritaskan kelas penyakit apabila terdeteksi bersamaan dengan daun sehat.
* **Dashboard Beranda Bento:** Menampilkan donat rasio kesehatan tanaman, pemindaian terakhir, daftar tanaman prioritas yang perlu ditangani, grafik tren 7 hari, penyakit tersering, tips harian, dan aksi cepat.
* **Riwayat Lokal & Tag Lokasi Bedeng:** Menyimpan foto terkompresi, thumbnail, kotak deteksi, lokasi atau bedeng kebun, serta status penanganan ke SQLite via Drift secara lokal di perangkat.
* **Koreksi Pengguna & Ekspor ZIP:** Memungkinkan pengguna menandai hasil deteksi yang keliru dan mengekspor bundel berkas ZIP (`feedback.json` beserta foto) untuk bahan evaluasi model berikutnya.
* **Pengingat Lokal & Cuaca Opsional:** Menyediakan jadwal pengingat pemeriksaan ulang (`1`, `3`, atau `7` hari) dan kartu perkiraan risiko cuaca berbasis OpenMeteo yang bersifat opsional saat terhubung ke internet.
* **Antarmuka Terang & Font Plus Jakarta Sans:** Mengusung latar terang bersih (`#F3F3F1`), aksen hijau lime (`#8CC63F`), aksen semantik merah tomat (`#D93B26`), dan font `Plus Jakarta Sans` yang dibundel offline.

## Hasil Pelatihan dan Evaluasi Model

Model aktif yang dibundel di aplikasi berasal dari eksperimen **`E4_merged_n_640`** menggunakan arsitektur **Ultralytics YOLO26n** (`imgsz=640`, Ultralytics `8.4.227`) yang dilatih pada **17.936 gambar unik** dari empat sumber Kaggle dengan pencegahan kebocoran data berbasis hash MD5.

### Ringkasan Capaian Utama

| Metrik Evaluasi | Hasil | Keterangan |
| :--- | :--- | :--- |
| Total Dataset Unik | **17.936 gambar** | Gabungan 4 dataset Kaggle (`14.237` train unik, `3.144` val, `555` test) |
| Model Deployment Android | `best.tflite` (**2.69 MB**) | Varian LiteRT `w8a32` tanpa NMS (`2.822.037` byte) |
| mAP50 Split `val` (`.pt`) | **0.9467** | `mAP50:95 = 0.8943`, Precision `0.9609`, Recall `0.8995` |
| mAP50 Split `test` Gabungan (`.pt`) | **0.9580** | `mAP50:95 = 0.8694`, Precision `0.9392`, Recall `0.9139` |
| mAP50 Split `test` Gabungan (`best.tflite`) | **0.9526** | Selisih hanya `0.0054` lebih rendah vs `.pt` (target paritas `<= 0.03`) |
| mAP50 Uji Baseline `v4/test` (`best.tflite`) | **0.9995** | Meningkat dari `0.9666` pada eksperimen `E3` |
| False Positive Rate Non Tomat (`120` gambar) | **5.83%** | Diuji pada subset daun bukan tomat PlantDoc (`conf = 0.65`) |
| Puncak Skor F1 (`val`) | **0.93** | Tercapai pada ambang confidence `0.513` |

### Perbandingan Eksperimen Pelatihan

| ID | Model | `imgsz` | Ukuran `.pt` | Dataset & Perubahan Utama | `mAP50` (val) | `mAP50:95` (val) | Kelas Terlemah | Status |
| :--- | :--- | ---: | ---: | :--- | ---: | ---: | :--- | :--- |
| `E0` | `yolo26s` | 640 | 19.39 MB | Baseline `v4` (`701` gambar train) | 0.9966 | 0.8768 | `late_blight` (`0.797`) | Arsip baseline |
| `E1` | `yolo26s` | 800 | 19.42 MB | Resolusi input naik pada `v4` | 0.9961 | 0.8940 | `leaf_mold` (`0.821`) | Arsip resolusi |
| `E2` | `yolo26m` | 640 | N/A | Kandidat model menengah | N/A | N/A | N/A | Dilewati (terlalu berat di mobile) |
| `E3` | `yolo26n` | 640 | 5.21 MB | Kandidat awal mobile pada `v4` | 0.9860 | 0.8765 | `late_blight` (`0.757`) | Digantikan oleh `E4` |
| **`E4`** | **`yolo26n`** | **640** | **5.19 MB** | **Gabungan 4 sumber, upsampling 3x lapangan, 800 negatif non tomat** | **0.9467** | **0.8943** | `mosaic_virus` (`0.7794`) | **Model aktif di Tomasick** |

### Evaluasi Paritas Export & Uji Lintas Domain (`E4_merged_n_640`)

| Format Model | Split Evaluasi | Ukuran | Output Shape | `mAP50` | `mAP50:95` | Precision | Recall | Status |
| :--- | :--- | ---: | :--- | ---: | ---: | ---: | ---: | :--- |
| PyTorch (`best.pt`) | `merged_test` (555 img) | 5.19 MB | Tanpa NMS | 0.9580 | 0.8694 | 0.9392 | 0.9139 | Baseline `E4` |
| LiteRT FP32 (`best_e2e_fp32.tflite`) | `merged_test` (555 img) | 9.41 MB | `[(1, 300, 6)]` | 0.9540 | 0.7556 | 0.9708 | 0.8781 | Lolos paritas |
| **LiteRT `w8a32` (`best.tflite`)** | **`merged_test` (555 img)** | **2.69 MB** | `[(1, 300, 6)]` | **0.9526** | **0.7472** | **0.9487** | **0.8827** | **Model aktif aplikasi** |
| LiteRT `w8a32` (`best.tflite`) | `v4_test` (100 img) | 2.69 MB | `[(1, 300, 6)]` | 0.9995 | 0.7896 | 0.9792 | 0.9580 | Unggul vs `E3` (`0.9666`) |
| LiteRT `w8a32` (`best.tflite`) | `field_test` (43 img) | 2.69 MB | `[(1, 300, 6)]` | 0.5904 | 0.3393 | 0.5267 | 0.5518 | Uji kondisi kebun |

### Performa Per Kelas (`best.tflite` pada `merged_test`)

| ID | Label Model | Nama di Aplikasi | `AP50` | `AP50:95` |
| ---: | :--- | :--- | ---: | ---: |
| 0 | `bacterial_spot` | Bercak bakteri | 0.8986 | 0.7648 |
| 1 | `early_blight` | Bercak kering (early blight) | 0.8784 | 0.5462 |
| 2 | `healthy` | Sehat | 0.9694 | 0.7667 |
| 3 | `late_blight` | Hawar daun (late blight) | 0.9518 | 0.7435 |
| 4 | `leaf_mold` | Kapang daun | 0.9138 | 0.7162 |
| 5 | `mosaic_virus` | Virus mosaik | 1.0000 | 0.7767 |
| 6 | `septoria_spot` | Bercak septoria | 0.9154 | 0.7327 |
| 7 | `spotted_spider_mites` | Tungau laba laba | 1.0000 | 0.8035 |
| 8 | `target_spot` | Bercak target | 0.9988 | 0.8303 |
| 9 | `yellow_leaf_curl` | Keriting daun kuning (TYLCV) | 1.0000 | 0.7914 |

### Visualisasi Pelatihan dan Kurva Evaluasi

<table>
  <tr>
    <td align="center" width="50%">
      <img src="ml/evaluation/results.png" alt="Grafik Loss dan Metrik Pelatihan E4" /><br />
      <sub><b>Kurva Loss &amp; mAP per Epoch (`E4_merged_n_640`)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="ml/evaluation/confusion_matrix_normalized.png" alt="Confusion Matrix Ternormalisasi E4" /><br />
      <sub><b>Confusion Matrix Ternormalisasi (`E4_merged_n_640`)</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="ml/evaluation/PR_curve.png" alt="Kurva Precision Recall E4" /><br />
      <sub><b>Kurva Precision Recall (`mAP50 = 0.947` pada val)</b></sub>
    </td>
    <td align="center" width="50%">
      <img src="ml/evaluation/F1_curve.png" alt="Kurva F1 Confidence E4" /><br />
      <sub><b>Kurva F1 Confidence (Puncak `0.93` di `0.513`)</b></sub>
    </td>
  </tr>
</table>

## Hasil Rilis Aplikasi Android

Aplikasi **Tomasick** (`tomasick/`) telah dibangun dan dipublikasikan melalui rilis resmi GitHub **`v1.1.8` (Build 18)** yang dibangun lewat GitHub Actions:

| Aspek Rilis | Hasil Terverifikasi |
| :--- | :--- |
| Halaman Rilis GitHub | [Tomasick v1.1.8 (Build 18)](https://github.com/roxymayford/Daun-Computer-Vision/releases/tag/v1.1.8) |
| Unduhan Langsung APK | [tomasick_v1.1.8_build18.apk](https://github.com/roxymayford/Daun-Computer-Vision/releases/download/v1.1.8/tomasick_v1.1.8_build18.apk) (`70.876.593` byte / `67.6 MiB`, batas `<= 80 MiB`) |
| Checksum `SHA256` | `4687be69f249184002180c54436598eb8c773212ea565f78e165f1d0b1181e67` |
| Arsitektur ABI & SDK | Universal ARM (`ARM32 & ARM64`), `minSdk 24` (Android 7.0), `compileSdk 37` |
| Signing Sertifikat Rilis | Ditandatangani persisten lewat GitHub Actions Secrets (`CN=tomasick`, mendukung update menimpa instalasi lama) |
| Izin Aplikasi | `CAMERA` wajib; `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, `INTERNET`, dan `ACCESS_COARSE_LOCATION` opsional; bebas izin baca penyimpanan media |
| Fitur & Pengalaman Layar | 12 layar fungsional (`SCR01` hingga `SCR12`), onboarding gulir vertikal kata demi kata, Dashboard Bento, Riwayat galeri & kalender, dan bukti EDA di Layar Tentang |
| Kualitas Kode & Pengujian | Dilengkapi unit test, widget test, serta pengujian migrasi skema Drift v1 ke v2 (`flutter analyze` & `flutter test` dijalankan lokal) |

### Spesifikasi Kontrak Model di Aplikasi (`best.tflite`)

* **Input Tensor:** RGB berukuran `640x640`, layout NCHW `(1, 3, 640, 640)` bertipe `float32`, normalisasi `pixel / 255.0` dengan resize letterbox tanpa pengurangan mean atau standar deviasi.
* **Output Tensor:** Berbentuk `(1, 300, 6)` bertipe `float32` dengan format baris `[x1, y1, x2, y2, score, class_id]`. Model sudah berarsitektur `end2end` tanpa membutuhkan langkah NMS tambahan di sisi aplikasi.
* **Konfigurasi Runtime (`tomasick/assets/config/app_config.json`):** Ambang plugin `0.35`, ambang yakin `0.65`, batas `10 FPS` kamera langsung, jendela stabilisasi `1000 ms`, dan maksimal `2` kandidat saat status kurang yakin.

## Arsitektur dan Struktur Repository

Aplikasi Flutter mengikuti pola **berbasis fitur** (`Presentation` dengan Riverpod, `Domain` Dart murni, dan `Data` untuk akses plugin, SQLite Drift, serta berkas gambar lokal).

```mermaid
flowchart LR
  UI[Presentation: Layar & Riverpod] --> DOM[Domain: Entitas, ResultSummarizer, DashboardSummary]
  DOM --> DATA[Data: Repositories & Services]
  DATA --> PLG["ultralytics_yolo (CameraX + LiteRT)"]
  DATA --> DB[(SQLite via Drift v2)]
  DATA --> FS[(Penyimpanan Lokal: Foto, Thumbnail, ZIP)]
  DATA --> AS[(Aset Offline: best.tflite, diseases.json, tips.json)]
  DATA -. opsional online .-> OM[[OpenMeteo Forecast & Geocoding]]
```

```text
Daun-Computer-Vision/
├── README.md                                  # Dokumentasi utama monorepo
├── .github/workflows/build-apk.yml            # CI build, signing, & verifikasi APK rilis
├── ml/
│   ├── docs/
│   │   ├── eda_and_hyperparameters.md         # Audit dataset gabungan & hyperparameter E4
│   │   ├── experiments.md                     # Tabel eksperimen E0 hingga E4 & validasi export
│   │   ├── experiments_log.json               # Log metrik lengkap tiap eksperimen
│   │   └── plan_yolo26_tomato.md              # Rencana pipeline ML dari data hingga export
│   ├── evaluation/                            # Kurva hasil, confusion matrix, args.yaml, retrain_summary.json
│   ├── kaggle/                                # Script retrain gabungan 4 dataset via Kaggle GPU
│   ├── models/
│   │   ├── data.yaml                          # Skema 10 kelas daun tomat
│   │   ├── flutter/                           # best.tflite (2.69 MB), labels.txt, & varian cadangan
│   │   ├── onnx/                              # Model export ONNX (best.onnx & best_raw.onnx)
│   │   └── pytorch/                           # Checkpoint PyTorch terbaik (best.pt)
│   └── notebooks/
│       └── tomato_yolo26_pipeline.ipynb       # Notebook pelatihan & evaluasi komprehensif
└── tomasick/
    ├── README.md                              # Dokumentasi modul aplikasi Flutter
    ├── pubspec.yaml                           # Dependensi Flutter, font Plus Jakarta Sans, & aset
    ├── assets/                                # Model best.tflite, diseases.json, tips.json, ikon, foto
    ├── docs/                                  # Spesifikasi PRD, arsitektur, desain, data, & pengujian
    ├── lib/                                   # Kode sumber aplikasi (app/, core/, features/)
    └── test/                                  # Unit test, widget test, & uji migrasi skema Drift
```

## Indeks Dokumentasi

### Dokumentasi Aplikasi Tomasick (`tomasick/docs/`)

| Dokumen | Fokus Bahasan |
| :--- | :--- |
| [Ringkasan Modul Flutter](tomasick/README.md) | Panduan ringkas struktur kode, layar, dan perintah lokal aplikasi Tomasick |
| [Dokumen Kebutuhan Produk](tomasick/docs/PRD.md) | Latar belakang masalah, target pengguna, metrik sukses, dan daftar kebutuhan fungsional |
| [Alur Pengguna & Layar](tomasick/docs/USER-FLOWS.md) | Peta 12 layar aplikasi, diagram alur pengguna, state antarmuka, dan kriteria penerimaan |
| [Arsitektur Sistem](tomasick/docs/ARCHITECTURE.md) | Pembagian layer, isolasi thread, siklus hidup kamera, dan penanganan error |
| [Sistem Desain Visual](tomasick/docs/DESIGN.md) | Token warna terang (lime, tomat, amber), tipografi Plus Jakarta Sans, dan tata letak setiap layar |
| [Integrasi Model ML](tomasick/docs/ML-INTEGRATION.md) | Kontrak tensor `best.tflite`, peta label 10 kelas, konfigurasi ambang, dan uji paritas |
| [Model Data & Skema DB](tomasick/docs/DATA-MODEL.md) | Skema SQLite Drift v2, kebijakan penyimpanan gambar, format `diseases.json`, dan ekspor ZIP |
| [Basis Pengetahuan Penyakit](tomasick/docs/DISEASE-KNOWLEDGE.md) | Rangkuman gejala, penyebab, penanganan, dan sumber rujukan 10 kondisi daun tomat |
| [Keputusan Teknis (ADR)](tomasick/docs/TECH-DECISIONS.md) | Catatan ADR01 hingga ADR15 beserta daftar versi dependensi Flutter |
| [Strategi Pengujian](tomasick/docs/TESTING.md) | Daftar kasus uji unit, widget, integrasi, performa perangkat, dan daftar periksa rilis |
| [Peta Jalan Pengembangan](tomasick/docs/ROADMAP.md) | Progres milestone M1 hingga M7 serta backlog pengembangan lanjutan |

### Dokumentasi Pipeline ML (`ml/docs/`)

| Dokumen | Fokus Bahasan |
| :--- | :--- |
| [EDA & Hyperparameter E4](ml/docs/eda_and_hyperparameters.md) | Audit dataset gabungan 4 sumber, pemisahan bebas kebocoran data, dan augmentasi |
| [Tabel Eksperimen](ml/docs/experiments.md) | Perbandingan performa run `E0` hingga `E4` dan hasil validasi export LiteRT |
| [Rencana Pipeline YOLO26](ml/docs/plan_yolo26_tomato.md) | Panduan eksekusi pelatihan, validasi export, hingga penyusunan artefak model |

## Panduan Menjalankan

### Analisis & Pengujian Aplikasi Flutter (Lokal)

Pastikan Flutter SDK `3.50.1` (Dart `3.14.0`) telah tersedia di lingkungan pengembangan:

```bash
cd tomasick
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed .
DART_VM_OPTIONS="--old_gen_heap_size=768" flutter analyze
DART_VM_OPTIONS="--old_gen_heap_size=768" flutter test -j 1
```

### Build APK Rilis Android

Build APK rilis universal (`armeabi-v7a` dan `arm64-v8a`) dijalankan secara otomatis lewat GitHub Actions pada workflow `.github/workflows/build-apk.yml` saat terdapat pembaruan kode aplikasi di branch `main`, atau dijalankan secara manual di mesin dengan Android SDK terpasang:

```bash
cd tomasick
flutter build apk --release --target-platform android-arm,android-arm64
```

## Disclaimer & Lisensi

* **Alat Bantu Pengenalan Awal:** Hasil deteksi dan saran penanganan pada Tomasick merupakan informasi rangkuman dari rujukan pertanian terbuka untuk keperluan tugas mata kuliah Citra Digital, bukan diagnosis pasti atau pengganti saran penyuluh pertanian setempat.
* **Lisensi Model & Runtime:** Pipeline pelatihan dan integrasi `ultralytics_yolo` mengacu pada lisensi **AGPL 3.0** dari Ultralytics. Data prakiraan cuaca opsional bersumber dari layanan nonkomersial `OpenMeteo` (`Weather data by Open-Meteo.com`).
