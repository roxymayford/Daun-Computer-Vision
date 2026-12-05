# ROADMAP — tomasick

| Header | Isi |
|---|---|
| Tujuan | Milestone dan task kecil (1 task ≈ 1 sesi agent) |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | Semua dokumen di `docs/` |

Status task: `[ ]` belum, `[~]` dikerjakan, `[x]` selesai. Agent memperbarui status di file ini setelah task selesai dan test lulus.

```mermaid
flowchart LR
  M1[M1 Live MVP] --> M2[M2 Hasil + Info]
  M2 --> M3[M3 Ketidakpastian + Panduan]
  M2 --> M4[M4 Riwayat]
  M4 --> M5[M5 Feedback + Ekspor]
  M3 --> M6[M6 Tes & Rilis]
  M5 --> M6
```

## M1 — Live MVP

| Task | Isi | FR/NFR | Bergantung |
|---|---|---|---|
| [x] T1.1 | `flutter create` (org & package id), minSdk 24, `flutter_lints`, struktur folder ARCHITECTURE §2, catat versi Flutter di TECH-DECISIONS | NFR-04 | — |
| [x] T1.2 | Salin `best.tflite` + `labels.txt` dari `../ml/models/flutter/` ke `assets/models/`; buat `assets/config/app_config.json` + `AppConfig` loader + TC-23 | NFR-10 | T1.1 |
| [x] T1.3 | Tambah `ultralytics_yolo`; task verifikasi model: cetak shape input/output & skala koordinat, jawab ML-INTEGRATION OQ-1/OQ-2 | — | T1.2 |
| [x] T1.4 | go_router shell 3 tab (placeholder Riwayat/Ensiklopedia) + l10n ARB dasar + TC-01 | FR-01, FR-23, NFR-06 | T1.1 |
| [x] T1.5 | Izin kamera + state SCR-08 (pengaturan) | FR-22, NFR-02 | T1.4 |
| [x] T1.6 | SCR-02: `YOLOView` live + kotak + label Indonesia + confidence (TC-02) | FR-02 | T1.3, T1.5 |
| [x] T1.7 | FPS cap 10 + `ScanLifecycleController` stop/start (TC-03, TC-04) | FR-03, NFR-11 | T1.6 |
| [x] T1.8 | Hapus izin `INTERNET` dari manifest release; buat workflow GitHub Actions `../.github/workflows/build-apk.yml` di root monorepo (`working-directory: tomasick`; analyze, test, build APK universal, upload artifact) dan pastikan build pertama lulus di Actions | NFR-01 | T1.1 |

DoD M1: scan live di Poco M5, kotak stabil, berhenti saat pindah tab; TC-01..04, TC-23 lulus.

## M2 — Hasil foto diam + Info penyakit

| Task | Isi | FR/NFR | Bergantung |
|---|---|---|---|
| [x] T2.1 | Domain: `Detection`, `ConfidenceTier`, `ScanSummary`, `ResultSummarizer` + TC-09..12 | FR-08, FR-09, FR-10 | M1 |
| [x] T2.2 | `DetectorRepository.detectImage` (YOLO.predict), konversi koordinat ke gambar asli | FR-05, FR-06 | T2.1 |
| [x] T2.3 | Capture still dari SCR-02 (putuskan sumber still, ADR-03) | FR-05 | T2.2 |
| [x] T2.4 | Pilih galeri via `image_picker` (cek izin Android lama, ADR-10) | FR-06 | T2.2 |
| [x] T2.5 | SCR-04 Hasil: kotak + ringkasan + state Yakin/Kurang yakin/Tidak terdeteksi/healthy/error (TC-08, TC-13) | FR-07, FR-10, FR-11 | T2.3 |
| [x] T2.6 | `diseases.json` dari DISEASE-KNOWLEDGE + `DiseaseRepository` + TC-15 | FR-13 | T2.1 |
| [x] T2.7 | SCR-05 Info Penyakit (TC-14) + navigasi dari SCR-04 | FR-12 | T2.5, T2.6 |
| [x] T2.8 | SCR-09 Ensiklopedia (TC-27) | FR-21 | T2.7 |

DoD M2: capture/galeri → hasil → info penyakit berjalan; TC-05..14 (kecuali yang butuh DB), TC-15 lulus.

## M3 — Ketidakpastian live + Panduan foto

| Task | Isi | FR/NFR | Bergantung |
|---|---|---|---|
| [x] T3.1 | `LiveStabilizer` + panel ringkas live (TC-05) | FR-04 | M2 |
| [x] T3.2 | Overlay bingkai + SCR-03 Tips Foto (TC-17) | FR-15 | M1 |
| [x] T3.3 | SCR-01 Onboarding + disclaimer + flag `onboarding_done` + redirect (TC-16) | FR-14 | T1.4 |

DoD M3: TC-05, TC-16, TC-17 lulus.

## M4 — Riwayat lokal

| Task | Isi | FR/NFR | Bergantung |
|---|---|---|---|
| [x] T4.1 | drift DB: tabel `scans`, `detections`, `feedback`, index, snapshot skema v1 | — | M2 |
| [x] T4.2 | `ImageStore`: kompres 1280/JPEG 85, thumbnail 256, hapus, bersihkan yatim (isolate) | NFR-08, NFR-09 | T4.1 |
| [x] T4.3 | Simpan otomatis setelah analisis (kecuali Tidak terdeteksi) (TC-06, TC-13) | FR-16 | T4.2 |
| [x] T4.4 | SCR-06 Riwayat: daftar, filter kelas, total ukuran, state kosong (TC-18) | FR-17, FR-18 | T4.3 |
| [x] T4.5 | SCR-06a Detail + hapus satu/semua dengan konfirmasi (TC-19) | FR-17, FR-18 | T4.4 |

DoD M4: TC-06, TC-13, TC-18, TC-19 lulus di perangkat.

## M5 — Feedback + Ekspor

| Task | Isi | FR/NFR | Bergantung |
|---|---|---|---|
| [ ] T5.1 | SCR-07 Feedback dari SCR-04 & SCR-06a, tanda "dikoreksi" (TC-20) | FR-19 | M4 |
| [ ] T5.2 | SCR-10 Ekspor ZIP (`archive`, isolate) + share sheet (TC-26) | FR-20 | T5.1 |
| [ ] T5.3 | SCR-11 Tentang: versi app/model, disclaimer, lisensi, dataset (TC-28) | FR-24 | M1 |

DoD M5: TC-20, TC-26 lulus.

## M6 — Tes & Rilis

| Task | Isi | Bergantung |
|---|---|---|
| [ ] T6.1 | Pemilik proyek mengumpulkan dan melabeli set foto lapangan 50–100 foto | — (bisa paralel sejak M1) |
| [ ] T6.2 | Uji parity 20 foto (TC-M3) sebagai integration test | M2 |
| [ ] T6.3 | Uji kualitas lapangan + tuning ambang (TC-M4, TC-M5, TC-M6); update `app_config.json` | T6.1, M3 |
| [ ] T6.4 | Uji performa Poco M5 (TC-P1..P7); isi angka TBD di ML-INTEGRATION | M4 |
| [ ] T6.5 | Uji kondisi cahaya/sudut (TESTING §5) + TC-22, TC-25 | M5 |
| [ ] T6.6 | Review akhir mandiri konten `DISEASE-KNOWLEDGE.md` dan `assets/data/diseases.json` (pastikan bahasa alami sesuai skill `humanizer`, sumber lengkap, dan disclaimer tampil) | T2.6 |
| [ ] T6.7 | Build release universal ditandatangani lewat GitHub Actions (keystore dari Secrets), unduh artifact APK, selesaikan checklist rilis (TESTING §6) di Poco M5 | semua |

DoD M6: checklist rilis TESTING §6 tercentang semua.

## Backlog (ditunda)

| Item | Catatan |
|---|---|
| Kelas "bukan daun tomat" / background images / model gatekeeper | Retrain; pakai data feedback `not_tomato` |
| Retrain dengan data feedback | Dari ZIP ekspor |
| Contour / segmentasi | Label polygon + model `-seg` |
| Lokasi GPS / catatan lahan di riwayat | Izin tambahan |
| Bahasa Inggris | Tambah `app_en.arb` |
| Split APK per ABI / Play Store | Jika distribusi berubah |

## Pemetaan FR Must → task

| FR | Task | FR | Task |
|---|---|---|---|
| FR-01 | T1.4 | FR-12 | T2.7 |
| FR-02 | T1.6 | FR-13 | T2.6 |
| FR-03 | T1.7 | FR-14 | T3.3 |
| FR-04 | T3.1 | FR-15 | T3.2 |
| FR-05 | T2.2, T2.3 | FR-16 | T4.3 |
| FR-06 | T2.2, T2.4 | FR-17 | T4.4, T4.5 |
| FR-07 | T2.5 | FR-18 | T4.4, T4.5 |
| FR-08 | T2.1 | FR-19 | T5.1 |
| FR-09 | T2.1 | FR-22 | T1.5 |
| FR-10 | T2.1, T2.5 | FR-23 | T1.4 |
| FR-11 | T2.5 | | |
