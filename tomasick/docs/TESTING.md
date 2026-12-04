# TESTING — tomasick

| Header | Isi |
|---|---|
| Tujuan | Strategi test, test case, uji performa & kualitas model, checklist rilis |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | `PRD.md`, `USER-FLOWS.md`, `ML-INTEGRATION.md`, `DATA-MODEL.md` |

## 1. Strategi

| Level | Cakupan | Alat | Jalan di |
|---|---|---|---|
| Unit | Domain (`ResultSummarizer`, `LiveStabilizer`, tier), parser config & `diseases.json`, repository dengan fake | `flutter_test`, `mocktail` | CI lokal (`flutter test`) |
| Widget | Layar dengan provider di-override (state loading/kosong/error/tier) | `flutter_test` | lokal |
| Integration | Alur end-to-end, parity model, DB nyata | `integration_test` | Poco M5 (USB) |
| Manual | Performa, kondisi cahaya, lapangan | Checklist §5–§6 | Poco M5 |

Prinsip: plugin `ultralytics_yolo` tidak dipanggil di unit/widget test; `DetectorRepository` di-fake dengan daftar `Detection`.

## 2. Test case per FR Must

| TC | FR | Level | Langkah singkat | Lulus bila |
|---|---|---|---|---|
| TC-01 | FR-01, FR-23 | Widget | Start app dengan `onboarding_done=true` | Route awal `/scan`, 3 tab ada |
| TC-02 | FR-02 | Integration | Arahkan ke foto daun di layar/kertas | Kotak + label Indonesia + confidence tampil |
| TC-03 | FR-03 | Integration | Scan → pindah tab / home | Callback hasil berhenti; kamera dilepas (log) |
| TC-04 | FR-03 | Integration | Hitung callback hasil selama 10 s | ≤ 10/detik rata-rata |
| TC-05 | FR-04 | Unit | Urutan deteksi berganti kelas per frame ke `LiveStabilizer` | Output berubah hanya bila kelas baru mayoritas di jendela 1 s |
| TC-06 | FR-05, FR-16 | Integration | Tekan capture pada daun | SCR-04 tampil, 1 baris `scans` baru + file foto & thumbnail ada |
| TC-07 | FR-06 | Integration | Pilih foto fixture dari galeri | SCR-04 tampil dengan hasil |
| TC-08 | FR-07 | Widget | SCR-04 dengan 3 deteksi fake | 3 kotak digambar |
| TC-09 | FR-08 | Unit | Skor utama 0.70 / 0.65 / 0.64 / 0.35 / 0.34 | confident / confident / uncertain / uncertain / notDetected |
| TC-10 | FR-09 | Unit | `healthy` 0.90 + `early_blight` 0.50 | Utama `early_blight` |
| TC-11 | FR-09 | Unit | `healthy` 0.90 + `early_blight` 0.30 (di bawah ambang, tidak masuk) | Utama `healthy` |
| TC-12 | FR-10 | Unit + Widget | 3 kelas berbeda di tier uncertain | Kandidat = 2 kelas skor tertinggi; ajakan foto ulang tampil |
| TC-13 | FR-11, FR-16 | Unit + Integration | Foto tanpa daun | Pesan "tidak menemukan daun tomat"; tidak ada baris baru |
| TC-14 | FR-12 | Widget | Buka SCR-05 untuk tiap kelas | Semua bagian tampil, sumber ada |
| TC-15 | FR-13 | Unit | Parse `diseases.json` vs `labels.txt` | 10 entri, `class_id` identik dengan label map, `sources` ≥ 1 |
| TC-16 | FR-14 | Widget | Install baru → selesaikan onboarding → restart | Onboarding tidak muncul lagi |
| TC-17 | FR-15 | Widget | Tap tombol tips di SCR-02 | SCR-03 terbuka |
| TC-18 | FR-17 | Widget + Integration | 5 entri, filter `early_blight` | Hanya entri `early_blight`, urut terbaru |
| TC-19 | FR-18 | Integration | Hapus satu, lalu hapus semua | Baris + file terhapus; total ukuran = 0 |
| TC-20 | FR-19 | Integration | Feedback `not_tomato` + catatan dari SCR-04 dan dari SCR-06a | Baris `feedback`, `is_corrected=1`; edit = update, bukan duplikat |
| TC-21 | FR-22 | Integration | Tolak izin kamera | SCR-08 tampil; galeri tetap jalan; tombol pengaturan membuka OS settings |
| TC-22 | NFR-01 | Manual | Mode pesawat, jalankan semua alur | Semua fitur berfungsi; manifest tanpa `INTERNET` |
| TC-23 | NFR-10, ADR-07 | Unit | Validasi `app_config.json` | `tier_uncertain_min < tier_confident_min`, `plugin_conf_threshold = tier_uncertain_min` |
| TC-24 | DATA-MODEL §6 | Unit | Test migrasi drift (saat ada versi > 1) | Migrasi tiap versi lulus |
| TC-25 | NFR-11 | Manual | Rotasi, background/foreground, buka app kamera lain lalu kembali | Tidak crash, kamera pulih |

Should/Could (dikerjakan bila fitur dibuat): TC-26 FR-20 ekspor ZIP berisi `feedback.json` valid + gambar; TC-27 FR-21 10 kelas di Ensiklopedia; TC-28 FR-24 versi model tampil.

## 3. Uji performa di Poco M5

| TC | Metrik | Cara | Lulus |
|---|---|---|---|
| TC-P1 | FPS live | Log FPS rata-rata 60 s, daun di depan kamera | ≥ 8 (G-01) |
| TC-P2 | Latensi foto diam | Timestamp sebelum `predict` → hasil tampil, 20 foto | median ≤ 1 s (G-02) |
| TC-P3 | Cold start | Kill app → buka → kamera siap (log), 5 kali | median ≤ 3 s (G-03) |
| TC-P4 | Termal / throttling | Scan live 10 menit, catat FPS tiap menit + suhu baterai (`adb shell dumpsys battery`) | FPS tidak < 5, tanpa crash (G-04) |
| TC-P5 | RAM | `adb shell dumpsys meminfo <pkg>` saat live | Dicatat (TBD ambang setelah pengukuran pertama) |
| TC-P6 | Baterai | % baterai turun selama 10 menit live | Dicatat (TBD ambang) |
| TC-P7 | Delegate | Bandingkan GPU vs CPU untuk TC-P1/P2 | Pilih yang lebih cepat; catat di ML-INTEGRATION |

## 4. Uji kualitas model

| TC | Data | Metrik | Lulus |
|---|---|---|---|
| TC-M1 | Split `test` (100 gambar) | mAP50 `best.tflite` | ≥ 0.90 (G-05); saat ini 0.9666 |
| TC-M2 | Split `test` | Selisih mAP50 `.tflite` vs `.pt` | ≤ 0.03 (G-07) |
| TC-M3 | 20 foto parity (ML-INTEGRATION §9) | Kelas utama Python vs on-device | ≥ 19/20 sama, Δskor ≤ 0.05 |
| TC-M4 | Set foto lapangan 50–100 foto berlabel (beda dari dataset) | Akurasi kelas utama (setelah ringkasan FR-09) | ≥ 70% (G-06) |
| TC-M5 | Set lapangan | Sapuan ambang 0.30–0.70 → pilih `tier_*` | Ambang dipilih & dicatat di `app_config.json` + ML-INTEGRATION |
| TC-M6 | 10–20 foto daun non-tomat (cabai, terong) | % yang jatuh ke Tidak terdeteksi/Kurang yakin | Dicatat sebagai risiko (tanpa ambang lulus; masukan backlog kelas negatif) |

## 5. Kondisi cahaya dan sudut (manual, Poco M5)

| Kondisi | Variasi | Catat |
|---|---|---|
| Cahaya | Matahari terik, teduh, mendung, dalam ruang, sore | Tier & kelas benar/salah |
| Jarak | ±10 cm, ±30 cm, ±60 cm | |
| Sudut | Tegak lurus, miring 45°, bawah daun | |
| Latar | Daun di tanaman, daun dipetik di atas tanah/telapak tangan | |
| Blur | Tangan bergerak | |

Hasil masuk set lapangan (TC-M4) bila diberi label.

## 6. Checklist rilis APK

- [ ] Semua TC Must lulus; `flutter analyze` tanpa error; `dart format` bersih.
- [ ] TC-P1..P4 dan TC-M1..M4 lulus; hasil dicatat.
- [ ] `flutter build apk --release` universal, ≤ 80 MB (G-08), dijalankan di GitHub Actions (`.github/workflows/build-apk.yml` di root monorepo, `working-directory: tomasick`).
- [ ] Ditandatangani lewat GitHub Actions Secrets (`ANDROID_KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD`); keystore tidak pernah di-commit ke repo.
- [ ] Unduh artifact APK dari GitHub Actions, lalu pasang dan uji di Poco M5.
- [ ] Manifest: hanya izin kamera (+ media bila perlu di Android lama), tanpa `INTERNET`.
- [ ] minSdk 24 terverifikasi; install bersih di Poco M5 dan 1 perangkat lain bila ada.
- [ ] `model_version` dan versi app benar di SCR-11; lisensi AGPL-3.0 dicantumkan.
- [ ] `diseases.json` sesuai DISEASE-KNOWLEDGE terbaru; disclaimer tampil.
- [ ] Mode pesawat: semua alur jalan (TC-22).
