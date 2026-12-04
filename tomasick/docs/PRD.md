# PRD — tomasick

| Header | Isi |
|---|---|
| Tujuan | Sumber kebenaran kebutuhan produk tomasick (MVP) |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | `../../README.md`, `../../ml/docs/experiments.md` |

> Jika ada konflik antar dokumen, PRD menang.

## 1. Latar belakang dan masalah

- Penyakit daun tomat (bercak, hawar, virus, tungau) menurunkan hasil panen. Petani sering terlambat atau salah mengenali penyakitnya.
- Akses ke penyuluh terbatas dan sinyal di lahan sering tidak stabil, sehingga solusi berbasis cloud tidak andal.
- Model YOLO26n (10 kelas) sudah dilatih dan diekspor ke LiteRT (`best.tflite`, 2.69 MB). Yang belum ada: aplikasi Android yang menjalankannya **offline** dan memberi tahu pengguna **harus berbuat apa**.
- Konteks: proyek tugas, didistribusikan sebagai APK universal.

## 2. Target pengguna dan skenario

| Persona | Kebutuhan | Skenario |
|---|---|---|
| Petani tomat | Tahu penyakit + penanganan dengan cepat | Di lahan, sinyal lemah/tidak ada, HP kelas menengah, cahaya matahari terik |
| Penghobi / kebun rumah | Cek daun yang mencurigakan | Di halaman, ambil foto atau pilih dari galeri |
| Mahasiswa / penguji tugas | Demonstrasi deteksi on-device | Scan live, lihat kotak dan confidence |

## 3. Tujuan dan metrik sukses

| ID | Metrik | Target | Cara ukur |
|---|---|---|---|
| G-01 | FPS inference live di Poco M5 | ≥ 8 FPS (dibatasi maks. 10) | TC performa (TESTING) |
| G-02 | Latensi analisis foto diam (capture/galeri) | ≤ 1 detik dari foto tersedia sampai hasil tampil | TC performa |
| G-03 | Cold start sampai kamera siap | ≤ 3 detik | TC performa |
| G-04 | Scan live 10 menit | Tanpa throttling parah (FPS tidak turun < 5) dan tanpa crash | TC performa |
| G-05 | Kualitas model, split `test` | mAP50 ≥ 0.90 (saat ini `tflite_e2e_w8a32` = 0.9666) | Validasi Ultralytics |
| G-06 | Akurasi kelas teratas di set foto lapangan (50–100 foto) | ≥ 70% | TC kualitas model |
| G-07 | Parity `.tflite` vs `.pt` | Selisih mAP50 ≤ 0.03 | ML-INTEGRATION |
| G-08 | Ukuran APK universal (release) | ≤ 80 MB | Build release |

## 4. Scope MVP

Fitur inti: live detection + bounding box, mode foto (capture & galeri), info penyakit + penanganan, penanganan ketidakpastian, panduan foto, riwayat scan lokal, feedback "hasil salah?" + ekspor manual.

### Non-goals (ditunda / tidak dikerjakan)

| Non-goal | Alasan |
|---|---|
| Contour / segmentasi | Butuh label polygon + model `-seg` |
| Kelas "bukan daun tomat" / model gatekeeper | Butuh retrain; masuk backlog |
| Akun / login, cloud, sinkronisasi, upload otomatis | App 100% offline, tanpa izin `INTERNET` |
| Lokasi GPS pada riwayat | Izin minimal (kamera saja) |
| Bahasa Inggris | MVP Indonesia saja (teks sudah lewat l10n/ARB) |
| Update model OTA | Offline; model dibundel di APK |
| iOS | Target hanya Android |
| Merek dagang / dosis pestisida | Hanya nama bahan aktif umum + rujukan ke penyuluh |

## 5. Functional Requirements

| ID | Requirement | Prioritas |
|---|---|---|
| FR-01 | App membuka langsung ke layar kamera (tab Scan) setelah onboarding pertama selesai | Must |
| FR-02 | Live detection: preview kamera dengan bounding box, nama kelas (Indonesia), dan confidence per kotak | Must |
| FR-03 | Inference live dibatasi maks. 10 FPS dan dihentikan saat layar Scan tidak aktif / app di background | Must |
| FR-04 | Panel ringkas live menampilkan kelas dominan yang distabilkan (mayoritas ± 1 detik terakhir) | Must |
| FR-05 | Tombol capture: mengambil foto still lalu menjalankan analisis foto diam pada foto itu | Must |
| FR-06 | Pilih foto dari galeri lalu menjalankan analisis foto diam | Must |
| FR-07 | Layar Hasil: foto dengan semua kotak yang digambar + ringkasan hasil sesuai aturan FR-09/FR-10 | Must |
| FR-08 | Tiga tingkat hasil berdasarkan skor: Yakin (≥ 0.65), Kurang yakin (0.35–< 0.65), Tidak terdeteksi (semua < 0.35). Ambang disimpan di satu file konfigurasi | Must |
| FR-09 | Ringkasan multi-kotak: kelas skor tertinggi jadi hasil utama; jika ada penyakit dan `healthy`, penyakit diprioritaskan bila skornya ≥ ambang Kurang yakin; semua kotak tetap digambar | Must |
| FR-10 | Kurang yakin: tampilkan maksimal 2 kelas berbeda dengan skor tertinggi + ajakan foto ulang | Must |
| FR-11 | Tidak terdeteksi: pesan "tidak menemukan daun tomat / coba lebih dekat" + tips foto | Must |
| FR-12 | Layar Info Penyakit: nama Indonesia + nama umum, gejala, penyebab, tingkat keparahan, penanganan, pencegahan, kapan ke penyuluh, sumber | Must |
| FR-13 | Konten penyakit dibaca dari `assets/data/diseases.json` (offline), satu entri per kelas termasuk `healthy` | Must |
| FR-14 | Onboarding sekali saat pertama buka: cara foto yang baik + disclaimer "alat bantu, bukan diagnosis pasti", lalu permintaan izin kamera | Must |
| FR-15 | Overlay bingkai di live + tombol tips foto yang selalu bisa dibuka dari layar kamera | Must |
| FR-16 | Hasil capture/galeri otomatis tersimpan ke riwayat (termasuk Kurang yakin), kecuali Tidak terdeteksi | Must |
| FR-17 | Layar Riwayat: daftar scan (thumbnail, kelas, confidence, waktu), filter per kelas, buka detail | Must |
| FR-18 | Hapus satu entri riwayat dan hapus semua (dengan konfirmasi); tampilkan total ukuran penyimpanan | Must |
| FR-19 | Feedback "hasil salah?" dari layar Hasil dan detail Riwayat: pilih salah satu 10 kelas / "bukan daun tomat" / "tidak tahu" + catatan opsional; entri ditandai "dikoreksi" | Must |
| FR-20 | Ekspor feedback manual: ZIP (foto + JSON) dibagikan via share sheet Android atas inisiatif pengguna | Should |
| FR-21 | Tab Ensiklopedia: daftar 10 kelas, buka Info Penyakit tanpa scan | Should |
| FR-22 | Penanganan izin kamera ditolak: penjelasan + tombol buka pengaturan; galeri tetap bisa dipakai | Must |
| FR-23 | Navigasi bawah 3 tab: Scan, Riwayat, Ensiklopedia | Must |
| FR-24 | Layar Tentang: versi app, versi model, disclaimer, lisensi (termasuk AGPL-3.0 Ultralytics), sumber dataset | Could |

## 6. Non-Functional Requirements

| ID | Requirement | Prioritas |
|---|---|---|
| NFR-01 | 100% offline; manifest tidak meminta izin `INTERNET` | Must |
| NFR-02 | Izin runtime hanya kamera (galeri via Android Photo Picker, tanpa izin storage bila memungkinkan) | Must |
| NFR-03 | Performa sesuai G-01..G-04 di Poco M5 | Must |
| NFR-04 | minSdk 24 (Android 7.0), targetSdk sesuai syarat terbaru | Must |
| NFR-05 | APK release universal (semua ABI), ≤ 80 MB, ditandatangani | Must |
| NFR-06 | Bahasa UI Indonesia; semua teks UI lewat file ARB (l10n) | Must |
| NFR-07 | Inference tidak memblokir UI thread (tidak ada jank saat scan) | Must |
| NFR-08 | Foto riwayat dikompres: sisi terpanjang maks. 1280 px, JPEG kualitas ±85, + thumbnail | Must |
| NFR-09 | Semua data pengguna disimpan di penyimpanan internal app; tidak keluar perangkat kecuali via ekspor manual | Must |
| NFR-10 | Ambang confidence, FPS cap, dan path model di satu file konfigurasi | Must |
| NFR-11 | App tetap stabil saat rotasi, background/foreground, dan kamera dipakai app lain | Must |
| NFR-12 | Konten penyakit singkat dan mudah dipahami awam, dengan sitasi sumber | Must |

## 7. Asumsi, risiko, dependensi

| Jenis | Isi | Mitigasi |
|---|---|---|
| Asumsi | Plugin `ultralytics_yolo` mendukung model custom YOLO26 end2end `(1,300,6)` + metadata | Fallback `tflite_flutter` custom (ADR) |
| Risiko | Dataset kecil (701/200/100); `late_blight` lemah (test hanya 4 instance) | Set foto lapangan, feedback + backlog retrain |
| Risiko | Tidak ada kelas negatif: daun non-tomat bisa terklasifikasi sebagai penyakit | Disclaimer, panduan foto, state Kurang yakin; backlog kelas negatif |
| Risiko | Domain shift: dataset vs kamera HP di lahan | Uji lapangan G-06, tuning ambang |
| Risiko | Lisensi AGPL-3.0 (Ultralytics) | Diterima untuk tugas; dicantumkan di Tentang |
| Risiko | Konten penanganan dirangkum dari rujukan penyuluhan publik dan direview sendiri oleh pemilik proyek (tanpa pakar agronomi, konteks tugas Citra Digital) | Disclaimer alat bantu di onboarding, detail penyakit, dan Tentang; rujukan ke penyuluh setempat (BPP) untuk kasus parah; pestisida hanya bahan aktif umum tanpa merek/dosis |
| Dependensi | Model: `ml/models/flutter/best.tflite` + `labels.txt` | Disalin ke assets di M1 |
| Dependensi | Set foto lapangan 50–100 foto | Dikumpulkan sebelum M6 |

## 8. Open Questions

| # | Pertanyaan | Status |
|---|---|---|
| 1 | Jumlah kelas & kelas sehat/negatif | Terjawab: 10 kelas termasuk `healthy`; tanpa kelas negatif (backlog) |
| 2 | Offline atau koneksi opsional | Terjawab: 100% offline |
| 3 | Feedback lokal atau server | Terjawab: lokal + ekspor ZIP manual |
| 4 | Mode foto masuk MVP | Terjawab: capture + galeri Must |
| 5 | Min Android & ukuran APK | Terjawab: minSdk 24, APK universal ≤ 80 MB |
| 6 | Bahasa | Terjawab: Indonesia, siap l10n |
| 7 | Siapa yang mengumpulkan set foto lapangan dan kapan | Terjawab: pemilik proyek sendiri yang mengumpulkan dan melabeli set foto lapangan 50–100 foto (paralel sejak M1, selesai sebelum M6, terpisah dari dataset training) |
| 8 | Siapa pakar yang memverifikasi DISEASE-KNOWLEDGE | Terjawab: diverifikasi sendiri oleh pemilik proyek berbasis rujukan publik (tanpa pakar eksternal, karena kebutuhan tugas Citra Digital); tetap mencantumkan disclaimer alat bantu dan anjuran konsultasi ke penyuluh |
