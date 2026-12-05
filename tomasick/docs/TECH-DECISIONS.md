# TECH-DECISIONS — tomasick

| Header | Isi |
|---|---|
| Tujuan | Catatan keputusan teknis (ADR) |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | `PRD.md`, `USER-FLOWS.md`, `ARCHITECTURE.md`, `ML-INTEGRATION.md`, `DATA-MODEL.md` |

## ADR-01 — State management: Riverpod

| | |
|---|---|
| Konteks | Perlu state async (model, kamera, DB), lifecycle scan, dan mudah di-test |
| Opsi | Riverpod; Bloc/Cubit; Provider |
| Keputusan | **Riverpod** (`flutter_riverpod`, `Notifier`/`AsyncNotifier`) |
| Konsekuensi | Dependency injection lewat provider (repository bisa di-override di test); tim harus konsisten memakai satu gaya (tanpa codegen di MVP agar sederhana) |

## ADR-02 — Database lokal: drift

| | |
|---|---|
| Konteks | Riwayat + detections + feedback, relasi, filter, migrasi |
| Opsi | drift; sqflite; Isar/Hive |
| Keputusan | **drift** (SQLite), background isolate |
| Konsekuensi | Butuh `build_runner` untuk codegen; migrasi terstruktur + test skema (DATA-MODEL §6) |

## ADR-03 — Kamera: bawaan plugin `ultralytics_yolo`

| | |
|---|---|
| Konteks | Live detection butuh kamera + inference dengan latensi rendah |
| Opsi | Kamera bawaan `YOLOView` (CameraX native); `camera` package + inference terpisah |
| Keputusan | **`YOLOView`** untuk live; capture still lewat `YOLOViewController.capturePhoto(withOverlays: false)` (CameraX `ImageCapture` resolusi penuh + orientasi tegak otomatis, fallback `captureFrame` bila perangkat hanya mendukung 2 use-case) |
| Konsekuensi | Frame tidak melewati Dart (cepat), tapi kontrol frame terbatas pada API plugin |

## ADR-04 — Runtime inference: `ultralytics_yolo` (LiteRT)

| | |
|---|---|
| Konteks | Model YOLO26n `.tflite` end2end `(1,300,6)` dengan metadata tertanam |
| Opsi | Plugin resmi `ultralytics_yolo`; `tflite_flutter` custom |
| Keputusan | **`ultralytics_yolo`**: `YOLOView` (live) + `YOLO.predict` (foto diam). `tflite_flutter` hanya fallback bila uji parity (ML-INTEGRATION §9) atau target performa gagal |
| Konsekuensi | Lisensi AGPL-3.0 (diterima untuk tugas, dicantumkan di SCR-11); preprocessing/letterbox/delegate ditangani plugin; detail tensor tetap diverifikasi di M1 |

## ADR-05 — Strategi isolate

| | |
|---|---|
| Konteks | NFR-07: UI tidak boleh jank |
| Keputusan | Inference di thread native plugin; kompres foto/thumbnail/ZIP via `Isolate.run`; drift `createInBackground`; logika ringkasan di main isolate |
| Konsekuensi | Data yang dikirim ke isolate harus bisa dikirim (bytes/path), bukan objek UI |

## ADR-06 — Navigasi: go_router dengan shell 3 tab

| | |
|---|---|
| Konteks | FR-23: tab Scan, Riwayat, Ensiklopedia; layar detail di atas tab |
| Keputusan | **go_router** `StatefulShellRoute.indexedStack`; route awal `/scan`; `/onboarding` lewat redirect bila `onboarding_done=false` |
| Konsekuensi | Lifecycle kamera mengamati branch aktif (ARCHITECTURE §6) |

| Route | SCR |
|---|---|
| `/onboarding` | SCR-01 |
| `/scan` | SCR-02 (+ sheet SCR-03, state SCR-08) |
| `/scan/result` | SCR-04 |
| `/history`, `/history/:id` | SCR-06, SCR-06a |
| `/history/export` | SCR-10 |
| `/diseases`, `/diseases/:classId` | SCR-09, SCR-05 |
| `/about` | SCR-11 |

## ADR-07 — Konfigurasi di asset JSON

| | |
|---|---|
| Keputusan | Ambang, FPS cap, path & versi model di `assets/config/app_config.json` (ML-INTEGRATION §6) |
| Konsekuensi | Tuning tanpa ubah kode; nilai divalidasi saat start (unit test) |

## ADR-08 — Distribusi: APK universal

| | |
|---|---|
| Konteks | Proyek tugas, dibagikan langsung (bukan Play Store) |
| Keputusan | `flutter build apk --release --target-platform android-arm,android-arm64` (single universal ARM APK `armeabi-v7a` + `arm64-v8a`, tanpa `--split-per-abi`; meniadakan ABI emulator `x86`/`x86_64` agar ukuran tetap ≤ 80 MB), `applicationId = id.citradigital.tomasick`, `compileSdk = 37` (syarat `permission_handler_android 14.1.1`), `minSdk = 24`. Build dan signing dijalankan di GitHub Actions (ADR-11); keystore release persisten disimpan di GitHub Actions Secrets dan `versionCode` dinaikkan otomatis per build (`--build-number=${{ github.run_number }}`) agar APK baru dapat langsung menimpa instalasi sebelumnya (in-place update) |
| Konsekuensi | APK lebih besar dari split; ukuran dan signing diverifikasi dari artifact GitHub Actions |

## ADR-09 — Lokalisasi

| | |
|---|---|
| Keputusan | `flutter_localizations` + `intl`, file `app_id.arb`; tidak ada string UI hardcode |
| Konsekuensi | Menambah Inggris cukup dengan `app_en.arb` |

## ADR-10 — Galeri tanpa izin storage

| | |
|---|---|
| Keputusan | `image_picker` (memakai Android Photo Picker di Android 13+; fallback sistem di versi lama) |
| Konsekuensi | NFR-02 terpenuhi di Android modern dan Android 7–12 melalui `image_picker_android` (`PickVisualMedia` + backport Photo Picker Play Services); terverifikasi di manifest `image_picker_android 0.8.13+25` tidak menambahkan `READ_EXTERNAL_STORAGE` ataupun `READ_MEDIA_IMAGES` |

## ADR-11 — Build APK lewat GitHub Actions

| | |
|---|---|
| Konteks | Mesin pengembangan lokal hanya 2 GB RAM + 2 GB swap, tidak cukup untuk menjalankan Android SDK, Gradle, dan `flutter build apk` (risiko OOM) |
| Opsi | Build lokal dengan swap besar; build di GitHub Actions (`ubuntu-latest`, ~7 GB RAM) |
| Keputusan | Semua build APK (debug dan release universal) dijalankan di GitHub Actions lewat workflow `.github/workflows/build-apk.yml` di root monorepo `Daun-Computer-Vision/` (`working-directory: tomasick`; `timeout-minutes: 20`, setup Java 21, Flutter stable, `flutter pub get`, `flutter build apk --release --target-platform android-arm,android-arm64`, cek ukuran ≤ 80 MB, verifikasi izin & signature, upload artifact). Keystore release disimpan di GitHub Actions Secrets (`ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`). `dart format`, `flutter analyze`, dan `flutter test -j 1` dijalankan lokal di mesin ini sebelum push (tidak diulang di CI agar hemat menit runner), dan pemantauan status CI memakai jeda timer terjadwal (4 menit awal + 2 menit berikutnya, tanpa `gh run watch`/polling rapat) |
| Konsekuensi | Perlu push ke GitHub untuk menghasilkan APK; mesin lokal tetap ringan tanpa Android SDK/JDK |

## Dependency utama

Versi dikunci saat scaffold M1 dan dicatat di sini dari `pubspec.lock` (aturan: jangan menebak versi).

| Package | Fungsi | Versi |
|---|---|---|
| Flutter SDK (stable) | Framework | `3.50.1` (Dart `3.14.0`) |
| `material_ui` | Material widgets (bawaan template Flutter 3.50.1; menggantikan `flutter/material.dart` yang deprecated) | `1.12.0` (`^1.1.0`) |
| `ultralytics_yolo` | Kamera + inference | `0.8.1` (`^0.8.1`) |
| `flutter_riverpod` | State | `3.5.0` (`^3.5.0`) |
| `go_router` | Navigasi | `18.1.5` (`^18.1.5`) |
| `drift`, `drift_flutter`, `drift_dev`, `build_runner` | DB | `drift` `2.35.4` (`^2.35.4`), `drift_flutter` `0.3.1` (`^0.3.1`), `drift_dev` `2.35.3` (`^2.35.3`), `build_runner` `2.17.1` (`^2.17.1`) |
| `path_provider` | Direktori app | `2.1.6` (`^2.1.6`) |
| `image` | Kompres & thumbnail | `4.13.1` (`^4.13.1`) |
| `image_picker` | Galeri | `1.2.4` (`^1.2.4`) |
| `shared_preferences` | Flag onboarding | `2.5.6` (`^2.5.6`) |
| `permission_handler` | Izin kamera & buka pengaturan | `13.0.2` (`^13.0.2`) |
| `archive` | Buat ZIP | `4.7.1` (`^4.7.1`) |
| `share_plus` | Share sheet | `13.3.1` (`^13.3.1`) |
| `uuid` | Nama file | `4.6.0` (`^4.6.0`) |
| `logging` | Log | `1.3.0` (`^1.3.0`) |
| `flutter_localizations`, `intl` | l10n | SDK + `intl` `0.20.3` |
| `flutter_lints` / `very_good_analysis` | Lint | `flutter_lints` `6.0.0` (`^6.0.0`) |
| `mocktail` | Mock di test | `1.0.5` (`^1.0.5`) |

Menambah dependency di luar tabel ini perlu persetujuan.
