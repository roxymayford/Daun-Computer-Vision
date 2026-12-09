# Catatan Keputusan Teknis (ADR): Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Dokumentasi keputusan arsitektur (`ADR01` hingga `ADR15`) serta daftar pustaka terkunci |
| Status | Final |
| Versi | 1.2 (9 Desember 2026) |
| Dokumen Terkait | [PRD](PRD.md), [Alur Pengguna](USER-FLOWS.md), [Arsitektur](ARCHITECTURE.md), [Integrasi ML](ML-INTEGRATION.md), [Model Data](DATA-MODEL.md) |

## `ADR01`: Manajemen State Memakai Riverpod

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Dibutuhkan manajemen state asinkron (model ML, kamera, database), pengelolaan siklus hidup scan, serta kemudahan injeksi dependensi saat pengujian |
| Alternatif | Riverpod, Bloc atau Cubit, Provider |
| Keputusan | Memakai **Riverpod** (`flutter_riverpod` dengan `Notifier` dan `AsyncNotifier`) |
| Konsekuensi | Seluruh repository dapat di override secara bersih dalam pengujian unit maupun widget tanpa boilerplate berlebih |

## `ADR02`: Database Lokal Memakai Drift

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Penyimpanan relasional untuk tabel `scans`, `detections`, `feedback`, `locations`, dan `reminders` beserta dukungan migrasi bertahap |
| Alternatif | Drift, `sqflite`, Isar atau Hive |
| Keputusan | Memakai **Drift** di atas SQLite yang berjalan pada background isolate |
| Konsekuensi | Memerlukan `build_runner` untuk codegen serta mendukung snapshot skema dan uji migrasi terstruktur |

## `ADR03`: Pengendalian Kamera Lewat Plugin `ultralytics_yolo`

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Pemindaian langsung membutuhkan aliran pratinjau kamera dan inferensi berlatensi rendah |
| Alternatif | Kamera bawaan `YOLOView` (CameraX native) dibanding paket `camera` dengan jembatan inferensi terpisah |
| Keputusan | Memakai **`YOLOView`** untuk mode langsung, dan pengambilan foto diam lewat `YOLOViewController.capturePhoto(withOverlays: false)` untuk menangkap resolusi penuh dengan orientasi tegak otomatis (fallback `captureFrame` bila perangkat terbatas) |
| Konsekuensi | Frame diproses langsung di kode native sehingga jauh lebih cepat dan bebas overhead salinan byte ke Dart |

## `ADR04`: Runtime Inferensi LiteRT via `ultralytics_yolo`

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Model YOLO26n `.tflite` berarsitektur tanpa NMS `(1, 300, 6)` dengan metadata tertanam |
| Alternatif | Plugin resmi `ultralytics_yolo` dibanding wrapper manual `tflite_flutter` |
| Keputusan | Memakai **`ultralytics_yolo`** (`YOLOView` dan `YOLO.predict`), dengan `tflite_flutter` hanya sebagai opsi cadangan bila pengujian paritas gagal |
| Konsekuensi | Pra pemrosesan letterbox, normalisasi, dan manajemen delegate ditangani oleh plugin, serta mencantumkan lisensi `AGPL 3.0` di layar Tentang |

## `ADR05`: Strategi Eksekusi Isolate

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Menjaga UI thread tetap mulus sesuai `NFR07` |
| Keputusan | Inferensi berjalan di thread native plugin; kompresi foto, pembuatan thumbnail, serta pengemasan ZIP dijalankan di `Isolate.run`; kueri Drift berjalan di `NativeDatabase.createInBackground`; logika ringkasan ringan berjalan di main isolate |
| Konsekuensi | Parameter lintas isolate hanya membawa data serial seperti path atau byte tanpa referensi objek UI |

## `ADR06`: Navigasi dengan `go_router` Shell 5 Cabang

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Mengelola 4 tab navigasi dan 1 tombol FAB tengah beserta layar detail di atas shell |
| Keputusan | Memakai `go_router` `StatefulShellRoute.indexedStack` dengan enum `NavBranch { home, history, scan, encyclopedia, about }`, rute awal `/home`, pengalihan `/onboarding` bila `onboarding_done=false`, dan pengembalian `ResultExit` dari layar hasil |
| Konsekuensi | Siklus hidup kamera memantau `activeNavBranchProvider == NavBranch.scan` tanpa indeks numerik yang rapuh |

| Pola Rute | Layar Tujuan |
| :--- | :--- |
| `/onboarding` | `SCR01` |
| `/home` (`?highlight=scanId`) | `SCR12` |
| `/history`, `/history/:id` | `SCR06`, `SCR06a` |
| `/history/export` | `SCR10` |
| `/scan` | `SCR02` (bersama sheet `SCR03` dan state `SCR08`) |
| `/scan/result` | `SCR04` |
| `/diseases`, `/diseases/:classId` | `SCR09`, `SCR05` |
| `/about` | `SCR11` |

## `ADR07`: Konfigurasi Model dalam Aset JSON

| Aspek | Keterangan |
| :--- | :--- |
| Keputusan | Seluruh ambang confidence, batas FPS, serta lokasi dan versi model disimpan di `assets/config/app_config.json` |
| Konsekuensi | Kalibrasi ambang lapangan cukup mengubah konfigurasi tanpa menyentuh kode inti aplikasi |

## `ADR08`: Distribusi APK Rilis Universal ARM

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Aplikasi tugas dibagikan langsung sebagai berkas APK tunggal |
| Keputusan | Memakai target `android-arm,android-arm64` (`armeabi-v7a` dan `arm64-v8a`) tanpa ABI emulator x86 agar ukuran tetap di bawah batas 80 MiB, `applicationId = id.citradigital.tomasick`, `compileSdk = 37`, `minSdk = 24`, dan nomor versi otomatis bertambah per build CI agar pembaruan dapat menimpa instalasi lama tanpa menghapus riwayat |
| Konsekuensi | Berkas APK tunggal kompatibel di hampir seluruh ponsel Android fisik sambil tetap hemat ukuran (`68.3 MiB`) |

## `ADR09`: Lokalisasi Antarmuka

| Aspek | Keterangan |
| :--- | :--- |
| Keputusan | Seluruh teks antarmuka dikelola melalui `flutter_localizations`, `intl`, dan `lib/app/l10n/app_id.arb` tanpa teks tersembunyi di widget |
| Konsekuensi | Penambahan bahasa lain pada pengembangan mendatang cukup menambah berkas ARB baru |

## `ADR10`: Akses Galeri Tanpa Izin Penyimpanan

| Aspek | Keterangan |
| :--- | :--- |
| Keputusan | Memakai paket `image_picker` yang memanfaatkan Android Photo Picker resmi |
| Konsekuensi | Aplikasi bebas dari permintaan izin sensitif `READ_EXTERNAL_STORAGE` maupun `READ_MEDIA_IMAGES` sesuai `NFR02` |

## `ADR11`: Pembuatan & Signing APK via GitHub Actions

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Lingkungan pengembangan lokal berkapasitas 2 GB RAM difokuskan untuk pengkodean, pemformatan, analisis statis, dan pengujian, sedangkan kompilasi Gradle dan signing rilis dijalankan di runner CI |
| Keputusan | Workflow `.github/workflows/build-apk.yml` menjalankan build release universal dengan Java 21, Flutter `3.50.1`, cache Android SDK 37 dan NDK 28.2, verifikasi ukuran di bawah 80 MiB, pemeriksaan daftar izin manifest, serta penandatanganan persisten dari GitHub Actions Secrets (`CN=tomasick`) |
| Konsekuensi | Mesin lokal terhindar dari beban memori Gradle sambil memastikan setiap artefak APK rilis terverifikasi otomatis |

## `ADR12`: Kartu Cuaca Opsional (`OpenMeteo` + `http` + `geolocator`)

| Aspek | Keterangan |
| :--- | :--- |
| Konteks | Menyediakan informasi risiko kelembapan dan hujan saat online tanpa mengganggu penggunaan utama secara offline |
| Keputusan | Memakai API prakiraan dan pencarian kota `OpenMeteo` melalui paket `http` dengan batas waktu 4 detik, cache 2 jam di `shared_preferences`, dukungan lokasi otomatis kasar (`ACCESS_COARSE_LOCATION`) dan pencarian kota manual secara setara, serta atribusi `Weather data by Open-Meteo.com` |
| Konsekuensi | Saat perangkat offline tanpa cache yang valid, kartu cuaca otomatis disembunyikan tanpa memunculkan error |

## `ADR13`: Visualisasi Grafik Dashboard via `fl_chart`

| Aspek | Keterangan |
| :--- | :--- |
| Keputusan | Memakai pustaka `fl_chart` untuk grafik donat proporsi kesehatan dan grafik batang tren 7 hari yang dibungkus label aksesibilitas `Semantics` |
| Konsekuensi | Konsisten dengan token warna `Charcoal`, `Sand`, dan `Hot Pink` serta ramah pembaca layar TalkBack |

## `ADR14`: Pengingat Lokal dengan Mode Inexact

| Aspek | Keterangan |
| :--- | :--- |
| Keputusan | Memakai `flutter_local_notifications`, `timezone`, dan `flutter_timezone` dengan mode `AndroidScheduleMode.inexactAllowWhileIdle`, izin opsional `POST_NOTIFICATIONS`, dan `RECEIVE_BOOT_COMPLETED` |
| Konsekuensi | Menghindari izin sensitif alarm presisi tinggi sambil tetap menjaga pengingat bertahan sesudah ponsel dinyalakan ulang |

## `ADR15`: Penurunan Nilai Keparahan Secara Runtime

| Aspek | Keterangan |
| :--- | :--- |
| Keputusan | Tingkat keparahan (`sehat`, `sedang`, `tinggi`) tidak disimpan di kolom tabel `scans`, melainkan diturunkan saat runtime dari `primaryClassId` melalui `DiseaseRepository` |
| Konsekuensi | Pembaruan tingkat keparahan di `diseases.json` otomatis berlaku untuk seluruh riwayat terdahulu tanpa perlu migrasi database |

## Daftar Dependensi Utama (`pubspec.yaml`)

| Paket | Fungsi | Versi Terkunci |
| :--- | :--- | :--- |
| Flutter SDK (stable) | Framework aplikasi | `3.50.1` (Dart `3.14.0`) |
| `material_ui` | Widget antarmuka Material 3 bawaan Flutter 3.50.1 | `^1.1.0` |
| `ultralytics_yolo` | Kamera langsung dan inferensi LiteRT | `^0.8.1` |
| `flutter_riverpod` | Manajemen state dan injeksi dependensi | `^3.5.0` |
| `go_router` | Navigasi deklaratif berbasis shell 5 cabang | `^18.1.5` |
| `drift`, `drift_flutter`, `drift_dev`, `build_runner` | Database SQLite lokal dan codegen | `drift` `^2.35.4`, `drift_flutter` `^0.3.1`, `drift_dev` `^2.35.3`, `build_runner` `^2.17.1` |
| `path_provider` | Akses direktori dokumen privat aplikasi | `^2.1.6` |
| `image`, `image_picker` | Kompresi JPEG dan pemilih foto galeri | `image` `^4.13.1`, `image_picker` `^1.2.4` |
| `shared_preferences` | Penyimpanan preferensi onboarding dan cache cuaca | `^2.5.6` |
| `permission_handler` | Pengelolaan izin kamera dan pintasan pengaturan | `^13.0.2` |
| `archive`, `share_plus`, `uuid` | Pembuatan ZIP koreksi, share sheet, dan penamaan unik | `archive` `^4.7.1`, `share_plus` `^13.3.1`, `uuid` `^4.6.0` |
| `logging`, `flutter_localizations`, `intl` | Pencatatan log lokal serta format tanggal dan l10n | `logging` `^1.3.0`, `intl` `0.20.3` |
| `fl_chart` | Grafik donat dan batang pada Beranda | `^1.3.2` |
| `flutter_local_notifications`, `timezone`, `flutter_timezone` | Penjadwalan pengingat pemeriksaan ulang | `23.0.4` (`^23.0.4`), `^0.11.2`, `^5.1.1` |
| `http`, `geolocator` | Klien prakiraan `OpenMeteo` dan lokasi kasar opsional | `http` `^1.6.0`, `geolocator` `^14.0.1` |
| `flutter_lints`, `mocktail`, `flutter_launcher_icons` | Analisis statis, mock pengujian, dan pembuat ikon aplikasi | `flutter_lints` `^6.0.0`, `mocktail` `^1.0.5`, `flutter_launcher_icons` `^0.14.4` |
