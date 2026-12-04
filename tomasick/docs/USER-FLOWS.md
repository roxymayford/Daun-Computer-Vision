# USER-FLOWS — tomasick

| Header | Isi |
|---|---|
| Tujuan | Daftar layar, alur, state, dan acceptance criteria (tanpa visual) |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | `PRD.md` |

> Dokumen ini hanya mengatur perilaku. Keputusan visual menunggu `DESIGN.md`.

## 1. Daftar layar

| ID | Layar | Tujuan | Entry | Exit | FR |
|---|---|---|---|---|---|
| SCR-01 | Onboarding | Ajarkan cara foto + disclaimer, minta izin kamera | Buka app pertama kali | SCR-02 | FR-14 |
| SCR-02 | Scan (Kamera live) | Live detection, capture, galeri | Default setelah onboarding; tab Scan | SCR-03, SCR-04, SCR-08, tab lain | FR-01..06, FR-15, FR-22, FR-23 |
| SCR-03 | Tips Foto (sheet) | Tips ringkas cara foto | Tombol tips di SCR-02, SCR-04 | Kembali ke asal | FR-15, FR-11 |
| SCR-04 | Hasil | Tampilkan hasil analisis foto diam | Setelah capture/galeri | SCR-05, SCR-07, SCR-02 | FR-07..11, FR-16, FR-19 |
| SCR-05 | Info Penyakit | Detail penyakit + penanganan | Tap kelas di SCR-04, SCR-06, SCR-09 | Kembali | FR-12, FR-13 |
| SCR-06 | Riwayat | Daftar scan tersimpan | Tab Riwayat | SCR-06a, SCR-10 | FR-17, FR-18, FR-20 |
| SCR-06a | Detail Riwayat | Lihat ulang hasil tersimpan | Tap item SCR-06 | SCR-05, SCR-07, kembali | FR-17, FR-18, FR-19 |
| SCR-07 | Feedback (sheet) | Koreksi hasil salah | Tombol "hasil salah?" di SCR-04/SCR-06a | Kembali ke asal | FR-19 |
| SCR-08 | Izin Kamera Ditolak (state SCR-02) | Jelaskan & arahkan ke pengaturan | Izin ditolak | Pengaturan OS, galeri | FR-22 |
| SCR-09 | Ensiklopedia | Daftar 10 kelas | Tab Ensiklopedia | SCR-05 | FR-21 |
| SCR-10 | Ekspor Feedback | Buat ZIP & buka share sheet | Menu di SCR-06 | Share sheet OS | FR-20 |
| SCR-11 | Tentang | Versi app/model, disclaimer, lisensi | Menu di SCR-06/SCR-09 | Kembali | FR-24 |

## 2. Alur utama

```mermaid
flowchart TD
  A[Buka app] --> B{Onboarding sudah?}
  B -- belum --> C[SCR-01 Onboarding] --> D{Izin kamera}
  B -- sudah --> D
  D -- diberikan --> E[SCR-02 Live detection]
  D -- ditolak --> F[SCR-08 Izin ditolak] --> G[Pilih galeri]
  E -- capture --> H[Analisis foto diam]
  E -- galeri --> G --> H
  H --> I{Tingkat hasil}
  I -- Yakin / Kurang yakin --> J[Simpan otomatis ke riwayat] --> K[SCR-04 Hasil]
  I -- Tidak terdeteksi --> K2[SCR-04 state Tidak terdeteksi, tidak disimpan]
  K -- tap kelas --> L[SCR-05 Info Penyakit]
  K -- hasil salah? --> M[SCR-07 Feedback]
  K2 -- foto ulang --> E
```

## 3. Alur feedback "hasil salah?"

```mermaid
flowchart LR
  A[SCR-04 / SCR-06a] --> B[SCR-07 pilih label benar]
  B --> C{Pilihan}
  C --> D[Salah satu 10 kelas]
  C --> E[Bukan daun tomat]
  C --> F[Tidak tahu]
  D & E & F --> G[Catatan opsional] --> H[Simpan lokal, entri ditandai dikoreksi]
  H --> I[SCR-06 menu Ekspor] --> J[SCR-10 ZIP + share sheet]
```

## 4. State per layar

| Layar | State | Perilaku |
|---|---|---|
| SCR-02 | Loading model/kamera | Indikator memuat; tombol capture nonaktif |
| SCR-02 | Live, ada deteksi | Kotak + label + confidence; panel ringkas stabil (FR-04) |
| SCR-02 | Live, tidak ada deteksi ≥ 0.35 | Panel: "Arahkan ke satu daun tomat, lebih dekat" |
| SCR-02 | Live, banyak daun | Semua kotak digambar; panel pakai aturan FR-09 |
| SCR-02 | Izin ditolak (SCR-08) | Pesan alasan + tombol "Buka pengaturan" + tombol galeri |
| SCR-02 | Kamera error / dipakai app lain | Pesan error + tombol coba lagi |
| SCR-02 | Background / tab lain | Inference & kamera berhenti (FR-03) |
| SCR-04 | Memproses | Indikator memproses |
| SCR-04 | Yakin | Hasil utama + tombol ke Info Penyakit + "hasil salah?" |
| SCR-04 | Kurang yakin | Maks. 2 kemungkinan + ajakan foto ulang + "hasil salah?" |
| SCR-04 | Tidak terdeteksi | Pesan FR-11 + tips + tombol foto ulang; tidak disimpan |
| SCR-04 | `healthy` | Pesan daun tampak sehat + tips pencegahan (via SCR-05 `healthy`) |
| SCR-04 | Error (file rusak / gagal decode) | Pesan error + kembali |
| SCR-06 | Kosong | Pesan belum ada riwayat + ajakan scan |
| SCR-06 | Ada data | Daftar terbaru di atas, filter kelas, total ukuran penyimpanan |
| SCR-06 | Filter tanpa hasil | Pesan tidak ada scan untuk kelas ini |
| SCR-10 | Tidak ada feedback | Ekspor nonaktif + penjelasan |
| SCR-10 | Membuat ZIP / gagal | Indikator / pesan error |

## 5. Acceptance criteria

| ID | Fitur | Given / When / Then |
|---|---|---|
| AC-01 | Onboarding (FR-14) | Given app baru dipasang, When dibuka, Then SCR-01 tampil sekali dan tidak tampil lagi pada pembukaan berikutnya |
| AC-02 | Live (FR-02) | Given izin kamera diberikan, When daun tomat diarahkan ke kamera, Then kotak + label Indonesia + confidence muncul |
| AC-03 | Hemat daya (FR-03) | Given scan live aktif, When pindah tab atau app ke background, Then inference berhenti dan kamera dilepas |
| AC-04 | Panel stabil (FR-04) | Given deteksi berganti kelas tiap frame, When ditampilkan, Then panel hanya berubah jika kelas baru mayoritas ±1 detik terakhir |
| AC-05 | Capture (FR-05, FR-16) | Given live aktif, When tombol capture ditekan, Then foto still dianalisis, hasil Yakin/Kurang yakin tersimpan ke riwayat, dan SCR-04 tampil |
| AC-06 | Galeri (FR-06) | Given izin kamera ditolak, When pengguna memilih foto dari galeri, Then analisis berjalan normal |
| AC-07 | Tingkat hasil (FR-08) | Given skor tertinggi 0.70 / 0.50 / 0.20, When hasil ditampilkan, Then state Yakin / Kurang yakin / Tidak terdeteksi |
| AC-08 | Multi-kotak (FR-09) | Given kotak `healthy` 0.90 dan `early_blight` 0.50, When diringkas, Then hasil utama `early_blight` |
| AC-09 | Kurang yakin (FR-10) | Given state Kurang yakin, When SCR-04 tampil, Then maks. 2 kelas berbeda + ajakan foto ulang |
| AC-10 | Tidak terdeteksi (FR-11, FR-16) | Given tidak ada kotak ≥ 0.35, When analisis selesai, Then pesan FR-11 tampil dan tidak ada entri riwayat baru |
| AC-11 | Info penyakit (FR-12, FR-13) | Given hasil kelas X, When kelas di-tap, Then SCR-05 menampilkan semua bagian dari entri X di `diseases.json` |
| AC-12 | Riwayat (FR-17, FR-18) | Given ada entri, When filter kelas dipilih / entri dihapus, Then daftar menyesuaikan dan file foto ikut terhapus |
| AC-13 | Feedback (FR-19) | Given SCR-04/SCR-06a, When label benar dipilih dan disimpan, Then entri ditandai "dikoreksi" |
| AC-14 | Ekspor (FR-20) | Given ada ≥ 1 feedback, When ekspor ditekan, Then ZIP berisi foto + JSON dibuat dan share sheet terbuka |
| AC-15 | Ensiklopedia (FR-21) | Given tab Ensiklopedia, When dibuka, Then 10 kelas terdaftar dan masing-masing membuka SCR-05 |
| AC-16 | Offline (NFR-01) | Given mode pesawat aktif, When semua fitur dipakai, Then semuanya berfungsi |

## 6. Pemetaan FR → SCR

| FR | SCR | FR | SCR |
|---|---|---|---|
| FR-01 | SCR-02 | FR-13 | SCR-05 |
| FR-02 | SCR-02 | FR-14 | SCR-01 |
| FR-03 | SCR-02 | FR-15 | SCR-02, SCR-03 |
| FR-04 | SCR-02 | FR-16 | SCR-04 |
| FR-05 | SCR-02, SCR-04 | FR-17 | SCR-06, SCR-06a |
| FR-06 | SCR-02, SCR-04 | FR-18 | SCR-06, SCR-06a |
| FR-07 | SCR-04 | FR-19 | SCR-07 |
| FR-08 | SCR-04 | FR-20 | SCR-10 |
| FR-09 | SCR-02, SCR-04 | FR-21 | SCR-09 |
| FR-10 | SCR-04 | FR-22 | SCR-08 |
| FR-11 | SCR-04 | FR-23 | SCR-02, SCR-06, SCR-09 |
| FR-12 | SCR-05 | FR-24 | SCR-11 |
