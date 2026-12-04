# ARCHITECTURE — tomasick

| Header | Isi |
|---|---|
| Tujuan | Struktur sistem, modul, alur data, threading, lifecycle |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | `PRD.md`, `USER-FLOWS.md`, `TECH-DECISIONS.md` |

## 1. Gambaran sistem

App Flutter Android tunggal, 100% offline. Tidak ada backend.

```mermaid
flowchart LR
  subgraph App[Flutter app]
    UI[Presentation: screens + Riverpod providers]
    DOM[Domain: entities, ResultSummarizer, use cases]
    DATA[Data: repositories]
  end
  UI --> DOM --> DATA
  DATA --> PLG["ultralytics_yolo plugin (native: CameraX + LiteRT)"]
  DATA --> DB[(SQLite via drift)]
  DATA --> FS[(App documents dir: foto, thumbnail, ZIP)]
  DATA --> AS[(Assets: best.tflite, labels.txt, diseases.json, app_config.json)]
  PLG --> AS
```

## 2. Struktur folder (feature-first)

```
lib/
  main.dart                  # bootstrap, ProviderScope
  app/
    router.dart              # go_router, shell 3 tab
    l10n/                    # app_id.arb
  core/
    config/                  # AppConfig (baca assets/config/app_config.json)
    detection/               # Detection entity, ResultSummarizer, ConfidenceTier
    db/                      # drift database, DAO, migrasi
    storage/                 # ImageStore (kompres, thumbnail, hapus)
    logging/                 # AppLogger
    errors/                  # Failure types
  features/
    onboarding/              # SCR-01
    scan/                    # SCR-02, SCR-03, SCR-08 (YOLOView wrapper, stabilizer)
    result/                  # SCR-04 (analisis foto diam)
    disease_info/            # SCR-05, SCR-09 (DiseaseRepository)
    history/                 # SCR-06, SCR-06a
    feedback/                # SCR-07, SCR-10 (ExportService)
    about/                   # SCR-11
  # tiap feature: presentation/ domain/ data/
assets/
  models/best.tflite, labels.txt
  data/diseases.json
  config/app_config.json
test/  integration_test/
```

## 3. Layer

| Layer | Isi | Aturan |
|---|---|---|
| Presentation | Widget layar, Riverpod `Notifier`/`AsyncNotifier` | Tidak memanggil plugin/DB langsung |
| Domain | Entity (`Detection`, `ScanResult`, `Disease`, `Feedback`), `ResultSummarizer`, use case | Dart murni, tanpa Flutter/plugin → mudah di-unit-test |
| Data | `DetectorRepository`, `ScanRepository`, `DiseaseRepository`, `FeedbackRepository`, `ImageStore`, `ExportService` | Satu-satunya layer yang menyentuh plugin, drift, file, assets |

Kontrak domain utama (signature saja):

```dart
class Detection { String classId; double score; Rect box; } // box dalam koordinat gambar asli
enum ConfidenceTier { confident, uncertain, notDetected }
class ScanSummary { ConfidenceTier tier; String? primaryClassId; List<String> candidates; } // candidates ≤ 2
abstract class ResultSummarizer { ScanSummary summarize(List<Detection> detections); }
abstract class DetectorRepository { Future<List<Detection>> detectImage(Uint8List jpegBytes); }
```

## 4. Alur data

### 4.1 Live (SCR-02)

```mermaid
sequenceDiagram
  participant Cam as CameraX (native)
  participant P as ultralytics_yolo (native)
  participant W as YOLOView widget
  participant S as LiveStabilizer
  participant UI as Panel ringkas
  Cam->>P: frame
  P->>P: letterbox 640, inference LiteRT (GPU/CPU), filter skor
  P->>W: onResult(List<YOLOResult>) ≤ 10x/detik
  W->>W: gambar kotak (native overlay)
  W->>S: hasil → Detection
  S->>S: jendela ±1 detik, mayoritas kelas
  S->>UI: ScanSummary stabil
```

### 4.2 Foto diam (capture / galeri → SCR-04)

```mermaid
sequenceDiagram
  participant UI as Scan/Result
  participant R as DetectorRepository
  participant P as YOLO.predict (native)
  participant Sum as ResultSummarizer
  participant St as ScanRepository + ImageStore
  UI->>R: bytes foto (capture still / Photo Picker)
  R->>P: predict(bytes)
  P-->>R: detections (koordinat gambar asli)
  R-->>UI: List<Detection>
  UI->>Sum: summarize
  alt tier != notDetected
    UI->>St: simpan foto terkompres + thumbnail + baris scan + detections
  end
  UI->>UI: tampilkan SCR-04
```

## 5. Threading / isolate

| Pekerjaan | Tempat jalan |
|---|---|
| Kamera, preprocessing, inference live & foto | Thread native plugin (bukan UI thread Dart) |
| Kompres foto, thumbnail, buat ZIP | `Isolate.run` / `compute` |
| Query drift | Background isolate drift (`NativeDatabase.createInBackground`) |
| `ResultSummarizer`, `LiveStabilizer` | Main isolate (ringan, O(n) n ≤ 300) |

Detail keputusan: ADR-05.

## 6. Lifecycle kamera

| Event | Aksi |
|---|---|
| Tab Scan aktif & izin ada | Mulai kamera + inference |
| Pindah tab / push layar lain | Stop inference + lepas kamera |
| `AppLifecycleState.paused/inactive` | Stop inference + lepas kamera |
| `resumed` dan tab Scan aktif | Mulai ulang |
| Capture ditekan | Stop live → ambil still → buka SCR-04 |
| Izin dicabut saat app jalan | Masuk state SCR-08 |

Implementasi: `ScanLifecycleController` (Riverpod) mengamati route aktif + `AppLifecycleListener`.

## 7. Error handling

| Sumber | Failure | Perilaku |
|---|---|---|
| Model gagal dimuat | `ModelLoadFailure` | Pesan fatal di SCR-02 + log; galeri juga nonaktif |
| Kamera tidak tersedia/dipakai | `CameraFailure` | State error + coba lagi |
| Izin ditolak | `PermissionDenied` | SCR-08 |
| Decode foto gagal | `ImageDecodeFailure` | Pesan error di SCR-04 |
| DB / file gagal | `StorageFailure` | Snackbar; hasil tetap tampil walau tidak tersimpan |
| `diseases.json` tidak memuat kelas | `MissingDiseaseEntry` | Info minimal (nama kelas) + log; dicegah oleh unit test |

Repository mengembalikan hasil bertipe (sealed `Result<T, Failure>`); tidak melempar exception ke presentation.

## 8. Logging

- `AppLogger` di atas `package:logging`; level `info` di release, `fine` di debug.
- Log hanya ke logcat; tidak ada pengiriman keluar (NFR-01).
- Event yang dicatat: load model (durasi), FPS live rata-rata per 10 detik (debug), latensi foto diam, error.

## 9. Batasan performa

| Batasan | Nilai | Sumber |
|---|---|---|
| FPS cap live | 10 | NFR-10 / `app_config.json` |
| Ukuran input model | 640×640 | ML-INTEGRATION |
| Foto tersimpan | sisi panjang ≤ 1280 px, JPEG ±85 | NFR-08 |
| Target | G-01..G-04 | PRD |

## 10. Kepemilikan FR

| FR | Modul pemilik |
|---|---|
| FR-01, FR-23 | `app/router` |
| FR-02, FR-03, FR-04, FR-05, FR-06, FR-15, FR-22 | `features/scan` |
| FR-07, FR-10, FR-11, FR-16 | `features/result` |
| FR-08, FR-09 | `core/detection` (+ `core/config`) |
| FR-12, FR-13, FR-21 | `features/disease_info` |
| FR-14 | `features/onboarding` |
| FR-17, FR-18 | `features/history` (+ `core/db`, `core/storage`) |
| FR-19, FR-20 | `features/feedback` |
| FR-24 | `features/about` |
