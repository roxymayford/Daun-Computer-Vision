# Arsitektur Sistem: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Struktur sistem, pembagian modul, alur data, pengelolaan thread, dan siklus hidup kamera |
| Status | Final |
| Versi | 1.2 (9 Desember 2026) |
| Dokumen Terkait | [PRD](PRD.md), [Alur Pengguna](USER-FLOWS.md), [Keputusan Teknis](TECH-DECISIONS.md) |

## 1. Gambaran Sistem

Tomasick merupakan aplikasi Android tunggal berarsitektur **utama offline**, dengan koneksi internet opsional khusus untuk memuat kartu perkiraan cuaca dari `OpenMeteo`. Aplikasi berjalan sepenuhnya mandiri di perangkat pengguna tanpa backend.

```mermaid
flowchart LR
  subgraph App[Aplikasi Flutter Tomasick]
    UI[Presentation: Layar & Provider Riverpod]
    DOM[Domain: Entitas, ResultSummarizer, DashboardSummary, WeatherRiskEvaluator]
    DATA[Data: Repositories & Services]
  end
  UI --> DOM --> DATA
  DATA --> PLG["Plugin ultralytics_yolo (Native: CameraX + LiteRT)"]
  DATA --> DB[(SQLite via Drift)]
  DATA --> FS[(Direktori Privat App: Foto, Thumbnail, ZIP)]
  DATA --> AS[(Aset Offline: best.tflite, labels.txt, diseases.json, tips.json, app_config.json)]
  DATA -. opsional online .-> OM[[Layanan OpenMeteo Forecast & Geocoding]]
  DATA --> NOTIF[Notifikasi Lokal & Lokasi Kasar Opsional]
  PLG --> AS
```

## 2. Struktur Folder (Berbasis Fitur)

```text
lib/
  main.dart                  # Inisialisasi aplikasi dan ProviderScope
  app/
    nav_branch.dart          # Enum NavBranch { home, history, scan, encyclopedia, about }
    router.dart              # Konfigurasi go_router, shell 5 branch (4 tab dan FAB Scan)
    l10n/                    # Sumber teks lokalisasi bahasa Indonesia (app_id.arb)
  core/
    config/                  # AppConfig (memuat assets/config/app_config.json) dan AppVersion
    detection/               # Entitas Detection, ResultSummarizer, dan ConfidenceTier
    db/                      # Skema Drift v2, DAO (scan, feedback, location, reminder), migrasi
    storage/                 # ImageStore (kompresi, thumbnail, penghapusan berkas yatim)
    theme/                   # Token palet 3 warna dan gaya tipografi Helvetica
    widgets/                 # Komponen UI bersama dan bilah navigasi mengambang
    logging/                 # AppLogger lokal
    errors/                  # Definisi tipe Failure dan Result
  features/
    intro/                   # Animasi pembuka saat aplikasi baru dijalankan
    onboarding/              # SCR01 panduan pemotretan, disclaimer, dan izin kamera
    dashboard/               # SCR12 ringkasan kebun, tren 7 hari, tips harian, aksi cepat
    scan/                    # SCR02, SCR03, SCR08 pembungkus YOLOView dan stabilizer
    result/                  # SCR04 analisis foto diam dan ringkasan hasil
    disease_info/            # SCR05 dan SCR09 katalog serta detail penyakit
    history/                 # SCR06 dan SCR06a daftar dan detail riwayat pemindaian
    locations/               # Manajemen label lokasi atau bedeng kebun
    reminders/               # Penjadwal notifikasi pengingat tindak lanjut lokal
    weather/                 # Evaluasi risiko cuaca opsional (OpenMeteo, geolocator, geocoding)
    feedback/                # SCR07 dan SCR10 koreksi label dan ekspor berkas ZIP
    about/                   # SCR11 info aplikasi, pembuat, lisensi, dan bukti EDA model
assets/
  models/                    # best.tflite dan labels.txt
  data/                      # diseases.json dan tips.json
  fonts/                     # Lima varian keluarga font Helvetica
  icon/                      # Aset ikon peluncur adaptive dan monochrome
  images/                    # Foto onboarding, avatar pembuat, dan grafik evaluasi ML
  config/                    # app_config.json
test/                        # Pengujian unit, widget, dan migrasi database
integration_test/            # Pengujian integrasi perangkat Android
```

## 3. Pemisahan Layer

| Layer | Isi Komponen | Aturan Ketergantungan |
| :--- | :--- | :--- |
| `Presentation` | Widget layar serta `Notifier` dan `AsyncNotifier` Riverpod | Tidak pernah memanggil plugin native atau SQLite secara langsung |
| `Domain` | Entitas (`Detection`, `ScanResult`, `DiseaseInfo`, `FeedbackEntry`), `ResultSummarizer`, logika bisnis | Dart murni tanpa import plugin atau widget Flutter agar mudah diuji unit |
| `Data` | Implementasi repository (`DetectorRepository`, `ScanRepository`, `DiseaseRepository`, `FeedbackRepository`, `ImageStore`, `ExportService`) | Satu satunya layer yang berinteraksi dengan plugin, Drift, sistem berkas, dan HTTP |

Kontrak utama pada layer domain:

```dart
class Detection { String classId; double score; Rect box; } // box dalam koordinat gambar asli
enum ConfidenceTier { confident, uncertain, notDetected }
class ScanSummary { ConfidenceTier tier; String? primaryClassId; List<String> candidates; } // candidates <= 2
abstract class ResultSummarizer { ScanSummary summarize(List<Detection> detections); }
abstract class DetectorRepository { Future<List<Detection>> detectImage(Uint8List jpegBytes); }
```

## 4. Alur Data

### 4.1 Pemindaian Kamera Langsung (`SCR02`)

```mermaid
sequenceDiagram
  participant Cam as CameraX (Native)
  participant P as ultralytics_yolo (Native)
  participant W as Widget YOLOView
  participant S as LiveStabilizer
  participant UI as Panel Ringkas
  Cam->>P: Frame kamera
  P->>P: Letterbox 640, inferensi LiteRT, filter skor
  P->>W: onResult(List<YOLOResult>) maksimal 10x per detik
  W->>W: Gambar kotak overlay native
  W->>S: Konversi hasil ke Detection
  S->>S: Jendela 1 detik, ambil kelas mayoritas
  S->>UI: Tampilkan ScanSummary stabil
```

### 4.2 Analisis Foto Diam (`SCR04`)

```mermaid
sequenceDiagram
  participant UI as Layar Scan atau Hasil
  participant R as DetectorRepository
  participant P as YOLO.predict (Native)
  participant Sum as ResultSummarizer
  participant St as ScanRepository & ImageStore
  UI->>R: Byte foto dari tangkapan kamera atau Photo Picker
  R->>P: predict(bytes)
  P-->>R: Daftar deteksi dalam koordinat gambar asli
  R-->>UI: List<Detection>
  UI->>Sum: summarize(detections)
  alt tier != notDetected
    UI->>St: Simpan foto terkompresi, thumbnail, catatan scan, dan deteksi
  end
  UI->>UI: Render hasil akhir di SCR04
```

## 5. Pengelolaan Thread & Isolate

| Jenis Pekerjaan | Lokasi Eksekusi |
| :--- | :--- |
| Pratinjau kamera, pra pemrosesan citra, dan inferensi model | Thread native plugin di luar UI thread Dart |
| Kompresi gambar riwayat, pembuatan thumbnail, dan pengemasan ZIP | `Isolate.run` atau `compute` |
| Operasi baca tulis database SQLite Drift | Background isolate Drift (`NativeDatabase.createInBackground`) |
| `ResultSummarizer` dan `LiveStabilizer` | Main isolate karena ringan ber kompleksitas `O(n)` dengan `n <= 300` |

Rincian keputusan arsitektur isolate tercatat pada `ADR05` di [Keputusan Teknis](TECH-DECISIONS.md).

## 6. Siklus Hidup Kamera

| Kejadian | Tindakan Sistem |
| :--- | :--- |
| Tab Scan (`NavBranch.scan`) aktif dan izin kamera tersedia | Memulai pratinjau kamera serta aliran inferensi |
| Berpindah ke tab lain (`home`, `history`, `encyclopedia`, `about`) atau mendorong layar detail | Menghentikan inferensi dan melepas sumber daya kamera |
| Aplikasi berpindah ke `AppLifecycleState.paused` atau `inactive` | Menghentikan inferensi dan melepas kamera |
| Aplikasi kembali ke `resumed` saat tab Scan masih aktif | Mengaktifkan kembali pratinjau dan inferensi kamera |
| Tombol ambil foto ditekan | Menghentikan aliran langsung sementara, menangkap foto resolusi penuh, lalu membuka `SCR04` |
| Izin kamera dicabut ketika aplikasi berjalan | Beralih ke tampilan state izin ditolak (`SCR08`) |

Siklus hidup tersebut dikendalikan oleh `ScanLifecycleController` berbasis Riverpod yang memantau `activeNavBranchProvider == NavBranch.scan` dan `AppLifecycleListener`.

## 7. Penanganan Error

| Sumber Kegagalan | Tipe Failure | Perilaku Antarmuka |
| :--- | :--- | :--- |
| Model gagal dimuat | `ModelLoadFailure` | Menampilkan pesan error fatal di `SCR02` dan menonaktifkan analisis galeri |
| Kamera tidak tersedia atau dipakai aplikasi lain | `CameraFailure` | Menampilkan tampilan gangguan kamera beserta tombol coba lagi |
| Izin kamera ditolak | `PermissionDenied` | Menampilkan `SCR08` dengan tautan ke pengaturan sistem dan galeri |
| Dekode foto gagal | `ImageDecodeFailure` | Menampilkan pesan gagal memproses berkas pada `SCR04` |
| Penyimpanan lokal atau DB gagal | `StorageFailure` | Menampilkan snackbar peringatan; hasil deteksi tetap ditampilkan kepada pengguna |
| Entri `diseases.json` tidak lengkap | `MissingDiseaseEntry` | Menampilkan informasi minimal berdasarkan nama kelas dan dicatat pada log |

Seluruh repository mengembalikan tipe aman `Result<T, Failure>` tanpa melempar pengecualian mentah ke layer presentasi.

## 8. Pencatatan Log

* Pencatatan memakai `AppLogger` di atas paket `logging` dengan level `info` pada mode rilis dan `fine` pada mode debug.
* Seluruh log hanya tertulis di logcat lokal perangkat tanpa pengiriman ke jaringan eksternal (`NFR01`).
* Kejadian yang dipantau meliputi durasi pemuatan model, rata rata FPS langsung tiap 10 detik saat debug, latensi foto diam, serta pesan error sistem.

## 9. Batasan Performa

| Parameter | Batas Target | Sumber Aturan |
| :--- | :--- | :--- |
| Batas FPS kamera langsung | Maksimal 10 FPS | `NFR10` dan `app_config.json` |
| Dimensi input tensor model | `640x640` piksel | [Integrasi ML](ML-INTEGRATION.md) |
| Ukuran foto tersimpan di riwayat | Sisi panjang maksimal 1280 px, JPEG kualitas 85 | `NFR08` |
| Target performa perangkat | Memenuhi `G01` sampai `G04` | [PRD](PRD.md) |

## 10. Kepemilikan Fitur per Modul

| ID Kebutuhan | Modul Pemilik |
| :--- | :--- |
| `FR01`, `FR23` | `app/router`, `app/nav_branch` |
| `FR02`, `FR03`, `FR04`, `FR05`, `FR06`, `FR15`, `FR22` | `features/scan` |
| `FR07`, `FR10`, `FR11`, `FR16` | `features/result` |
| `FR08`, `FR09` | `core/detection`, `core/config` |
| `FR12`, `FR13`, `FR21` | `features/disease_info` |
| `FR14` | `features/onboarding` |
| `FR17`, `FR18` | `features/history`, `core/db`, `core/storage` |
| `FR19`, `FR20` | `features/feedback` |
| `FR24` | `features/about` |
| `FR25`, `FR26`, `FR27`, `FR28` | `features/dashboard`, `features/history`, `features/disease_info` |
| `FR29` | `features/locations`, `core/db` |
| `FR30` | `features/reminders`, `core/db` |
| `FR31` | `features/weather` |
