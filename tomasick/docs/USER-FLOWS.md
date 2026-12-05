# USER-FLOWS — tomasick

| Header | Isi |
|---|---|
| Tujuan | Daftar layar, alur, state, dan acceptance criteria (tanpa visual) |
| Status | final |
| Versi | 1.1 (2026-12-05) |
| Dirujuk | `PRD.md` |

> Dokumen ini hanya mengatur perilaku. Keputusan visual menunggu `DESIGN.md`.

## 1. Daftar layar

| ID | Layar | Tujuan | Entry | Exit | FR |
|---|---|---|---|---|---|
| SCR-01 | Onboarding | Ajarkan cara foto + disclaimer, minta izin kamera | Buka app pertama kali | SCR-12 | FR-14 |
| SCR-02 | Scan (Kamera live) | Live detection, capture, galeri | FAB Scan; Quick Action Scan | SCR-03, SCR-04, SCR-08, tab lain | FR-02..06, FR-15, FR-22, FR-23 |
| SCR-03 | Tips Foto (sheet) | Tips ringkas cara foto | Tombol tips di SCR-02, SCR-04 | Kembali ke asal | FR-15, FR-11 |
| SCR-04 | Hasil | Tampilkan hasil analisis foto diam, tag lokasi, tawarkan pengingat | Setelah capture/galeri (dari SCR-02 atau Quick Action Galeri SCR-12) | SCR-05, SCR-07, SCR-12 (`done`), SCR-02 (`retake`) | FR-07..11, FR-16, FR-19, FR-29, FR-30 |
| SCR-05 | Info Penyakit | Detail penyakit + penanganan | Tap kelas di SCR-04, SCR-06, SCR-09, SCR-12 | Kembali | FR-12, FR-13 |
| SCR-06 | Riwayat | Daftar scan tersimpan | Tab Riwayat; "Lihat semua" di SCR-12 | SCR-06a, SCR-10 | FR-17, FR-18, FR-20, FR-26, FR-29 |
| SCR-06a | Detail Riwayat | Lihat ulang hasil tersimpan, ubah lokasi, tandai ditangani | Tap item SCR-06 atau SCR-12 | SCR-05, SCR-07, kembali | FR-17..19, FR-26, FR-29 |
| SCR-07 | Feedback (sheet) | Koreksi hasil salah | Tombol "hasil salah?" di SCR-04/SCR-06a | Kembali ke asal | FR-19 |
| SCR-08 | Izin Kamera Ditolak (state SCR-02) | Jelaskan & arahkan ke pengaturan | Izin ditolak | Pengaturan OS, galeri | FR-22 |
| SCR-09 | Ensiklopedia | Daftar 10 kelas | Tab Ensiklopedia | SCR-05 | FR-21 |
| SCR-10 | Ekspor Feedback | Buat ZIP & buka share sheet | Menu di SCR-06 | Share sheet OS | FR-20 |
| SCR-11 | Tentang | Versi app/model, privasi cuaca, atribusi, disclaimer, lisensi | Tab Tentang | Tab lain | FR-24 |
| SCR-12 | Beranda (Dashboard) | Ringkasan kesehatan, scan terakhir, perlu perhatian, tren 7 hari, penyakit tersering, risiko cuaca opsional, tips harian, Quick Action | Default setelah onboarding; tab Beranda; tap notifikasi (`/home?highlight=id`); keluar `done` dari SCR-04 | SCR-02, SCR-04, SCR-05, SCR-06, SCR-06a | FR-01, FR-23, FR-25..31 |

## 2. Alur utama

```mermaid
flowchart TD
  A[Buka app] --> B{Onboarding sudah?}
  B -- belum --> C[SCR-01 Onboarding] --> H0[SCR-12 Beranda]
  B -- sudah --> H0
  H0 -- Quick Action Scan / FAB --> D{Izin kamera}
  H0 -- Quick Action Galeri --> G[Pilih galeri] --> H[Analisis foto diam]
  D -- diberikan --> E[SCR-02 Live detection]
  D -- ditolak --> F[SCR-08 Izin ditolak] --> G
  E -- capture --> H
  E -- galeri --> G
  H --> I{Tingkat hasil}
  I -- Yakin / Kurang yakin --> J[Simpan otomatis ke riwayat] --> K[SCR-04 Hasil]
  I -- Tidak terdeteksi --> K2[SCR-04 state Tidak terdeteksi, tidak disimpan]
  K -- tap kelas --> L[SCR-05 Info Penyakit]
  K -- hasil salah? --> M[SCR-07 Feedback]
  K -- Kembali / Selesai --> H0
  K -- Foto ulang --> E
  K2 -- foto ulang --> E
  N([Notifikasi pengingat]) -- "/home?highlight=scanId" --> H0
```

### 2.1 Alur Dashboard, Pengingat, dan Cuaca Opsional (`SCR-12`)

- **Tandai ditangani & undo:** di bagian Perlu perhatian (`SCR-12`) atau di `SCR-06a`, pengguna dapat menandai scan `confident` dengan severity `tinggi` sebagai sudah ditangani (`handled_at` diisi, pengingat aktif dibatalkan). Item langsung hilang dari Perlu perhatian dan dapat dibatalkan lewat snackbar Undo.
- **Label lokasi/bedeng:** pengguna memilih atau membuat label lokasi pada sheet di `SCR-04` atau `SCR-06a`, lalu memfilter ringkasan `SCR-12` dan `SCR-06` per lokasi.
- **Pengingat tindak lanjut:** setelah scan `sedang`/`tinggi`, `SCR-04` menawarkan pengingat lokal (`1`/`3`/`7` hari). Tap notifikasi membuka `/home?highlight=<scanId>` dan menyorot item terkait di Beranda.
- **Cuaca opsional:** saat perangkat online atau cache berumur < 2 jam, `SCR-12` menampilkan kartu risiko cuaca (atau ajakan pilih lokasi jika baru pertama kali dan sedang online). Pengguna bebas memilih **Deteksi otomatis (kasar)** maupun **Pilih kota manual (Geocoding)** dan berpindah mode kapan saja dari tombol lokasi di kartu cuaca. Saat offline atau request gagal tanpa cache, kartu cuaca tidak dirender tanpa pesan error.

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
| SCR-12 | Belum ada scan | Ilustrasi daun tomat + ajakan scan; section statistik disembunyikan; Tips hari ini & Quick Action tetap tampil |
| SCR-12 | Tidak ada severity Tinggi | Section Perlu perhatian menampilkan kartu hijau "Tidak ada yang perlu ditangani" |
| SCR-12 | Cuaca offline tanpa cache | Kartu risiko cuaca tidak dirender tanpa pesan error |
| SCR-12 | Cuaca gagal / 429 dengan cache lama | Menampilkan cache terakhir dengan keterangan "Diperbarui X jam lalu" |
| SCR-12 | Cuaca lokasi belum diset (online) | Kartu ringkas dengan tombol setara "Deteksi lokasi" dan "Pilih kota" |
| SCR-12 | Izin lokasi/notifikasi ditolak | Fitur tetap dapat dipakai lewat pilih kota manual atau tanpa dialog berulang |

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
| AC-16 | Offline (NFR-01) | Given mode pesawat aktif, When semua fitur inti dipakai, Then scan, hasil, riwayat, info, Beranda (tanpa cuaca), dan ekspor tetap berfungsi tanpa error |
| AC-17 | Dashboard & keluar hasil (FR-01, FR-25, FR-26) | Given user membuka app atau kembali dari SCR-04 (`done`), When masuk SCR-12, Then ringkasan langsung terbarui dan item Tinggi yang ditandai langsung hilang dari Perlu perhatian |
| AC-18 | Lokasi & filter (FR-29) | Given scan diberi tag lokasi X, When chip lokasi X dipilih di SCR-12, Then section 1–5 hanya menghitung scan berlokasi X |
| AC-19 | Pengingat lokal (FR-30) | Given pengingat dijadwalkan dari SCR-04, When notifikasi di-tap, Then SCR-12 terbuka dan menyorot item scan terkait |
| AC-20 | Cuaca opsional (FR-31) | Given mode offline tanpa cache, When SCR-12 dibuka, Then kartu cuaca tidak muncul; Given online dengan lokasi otomatis atau manual, When cuaca termuat, Then kartu risiko + "Perkiraan" + atribusi Open-Meteo tampil |

## 6. Pemetaan FR → SCR

| FR | SCR | FR | SCR |
|---|---|---|---|
| FR-01 | SCR-12 | FR-17 | SCR-06, SCR-06a |
| FR-02 | SCR-02 | FR-18 | SCR-06, SCR-06a |
| FR-03 | SCR-02 | FR-19 | SCR-07 |
| FR-04 | SCR-02 | FR-20 | SCR-10 |
| FR-05 | SCR-02, SCR-04 | FR-21 | SCR-09 |
| FR-06 | SCR-02, SCR-04, SCR-12 | FR-22 | SCR-08 |
| FR-07 | SCR-04 | FR-23 | SCR-02, SCR-06, SCR-09, SCR-11, SCR-12 |
| FR-08 | SCR-04 | FR-24 | SCR-11 |
| FR-09 | SCR-02, SCR-04 | FR-25 | SCR-12 |
| FR-10 | SCR-04 | FR-26 | SCR-12, SCR-06a, SCR-06 |
| FR-11 | SCR-04 | FR-27 | SCR-12 |
| FR-12 | SCR-05 | FR-28 | SCR-12 |
| FR-13 | SCR-05 | FR-29 | SCR-04, SCR-06, SCR-06a, SCR-12 |
| FR-14 | SCR-01 | FR-30 | SCR-04, SCR-12 |
| FR-15 | SCR-02, SCR-03 | FR-31 | SCR-12, SCR-11 |
| FR-16 | SCR-04 | | |
