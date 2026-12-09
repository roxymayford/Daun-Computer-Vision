# Alur Pengguna & Peta Layar: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Katalog seluruh layar aplikasi, diagram alur navigasi, state layar, dan kriteria penerimaan |
| Status | Final |
| Versi | 1.2 (9 Desember 2026) |
| Dokumen Terkait | [PRD](PRD.md), [Sistem Desain Visual](DESIGN.md) |

## 1. Daftar Layar Aplikasi (`SCR01` hingga `SCR12`)

| ID | Layar | Tujuan Utama | Titik Masuk | Titik Keluar | Kebutuhan |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `SCR01` | Onboarding | Mengajarkan cara memotret daun yang tepat, menampilkan disclaimer, dan meminta izin kamera | Saat aplikasi dibuka pertama kali | `SCR12` Beranda | `FR14` |
| `SCR02` | Scan (Kamera Langsung) | Pemindaian langsung, ambil foto penuh, dan buka galeri | Tombol FAB Scan atau aksi cepat Scan | `SCR03`, `SCR04`, `SCR08`, tab lain | `FR02` sampai `FR06`, `FR15`, `FR22`, `FR23` |
| `SCR03` | Tips Foto (Sheet) | Menyajikan 4 panduan singkat memotret daun | Tombol tips di `SCR02` dan `SCR04` | Kembali ke layar asal | `FR11`, `FR15` |
| `SCR04` | Hasil | Menampilkan foto beserta kotak deteksi, tag lokasi, dan penawaran pengingat | Sesudah tangkap foto atau pilih galeri | `SCR05`, `SCR07`, `SCR12` (`done`), `SCR02` (`retake`) | `FR07` sampai `FR11`, `FR16`, `FR19`, `FR29`, `FR30` |
| `SCR05` | Info Penyakit | Penjelasan gejala, penyebab, penanganan, pencegahan, dan rujukan | Ketuk kelas di `SCR04`, `SCR06`, `SCR09`, `SCR12` | Kembali | `FR12`, `FR13` |
| `SCR06` | Riwayat | Daftar pemindaian tersimpan, galeri foto, kalender, dan filter | Tab Riwayat atau tautan Lihat semua di `SCR12` | `SCR06a`, `SCR10` | `FR17`, `FR18`, `FR20`, `FR26`, `FR29` |
| `SCR06a` | Detail Riwayat | Melihat ulang hasil tersimpan, mengubah lokasi bedeng, menandai ditangani | Ketuk entri di `SCR06` atau `SCR12` | `SCR05`, `SCR07`, kembali | `FR17` sampai `FR19`, `FR26`, `FR29` |
| `SCR07` | Koreksi Hasil (Sheet) | Menyimpan koreksi label apabila prediksi kurang tepat | Tombol Hasil salah di `SCR04` atau `SCR06a` | Kembali ke asal | `FR19` |
| `SCR08` | Izin Kamera Ditolak | Menjelaskan kebutuhan kamera dan menawarkan jalur galeri | Izin kamera ditolak sistem | Pengaturan OS atau galeri | `FR22` |
| `SCR09` | Ensiklopedia | Daftar lengkap seluruh 10 kondisi daun tomat | Tab Ensiklopedia | `SCR05` | `FR21` |
| `SCR10` | Ekspor Koreksi | Mengemas berkas ZIP koreksi dan membuka share sheet | Tombol ekspor di `SCR06` | Share sheet Android | `FR20` |
| `SCR11` | Tentang | Info versi aplikasi, model, pembuat, privasi cuaca, lisensi, dan bukti EDA | Tab Tentang | Tab lain | `FR24` |
| `SCR12` | Beranda (Dashboard) | Ringkasan kesehatan kebun, scan terakhir, perlu perhatian, tren 7 hari, penyakit tersering, risiko cuaca, tips harian, dan aksi cepat | Rute awal setelah onboarding, tab Beranda, tap notifikasi, atau selesai dari `SCR04` | `SCR02`, `SCR04`, `SCR05`, `SCR06`, `SCR06a` | `FR01`, `FR23`, `FR25` sampai `FR31` |

## 2. Alur Utama Aplikasi

```mermaid
flowchart TD
  A[Buka Aplikasi] --> B{Onboarding Selesai?}
  B -->|belum| C[SCR01 Onboarding] --> H0[SCR12 Beranda]
  B -->|sudah| H0
  H0 -->|Aksi Cepat Scan / FAB| D{Izin Kamera}
  H0 -->|Aksi Cepat Galeri| G[Pilih Foto Galeri] --> H[Analisis Foto Diam]
  D -->|diberikan| E[SCR02 Kamera Langsung]
  D -->|ditolak| F[SCR08 Izin Ditolak] --> G
  E -->|ambil foto| H
  E -->|galeri| G
  H --> I{Tingkat Hasil}
  I -->|Yakin / Kurang yakin| J[Simpan ke Riwayat Lokal] --> K[SCR04 Hasil]
  I -->|Tidak terdeteksi| K2[SCR04 Tidak Terdeteksi, Tanpa Simpan]
  K -->|ketuk kelas| L[SCR05 Info Penyakit]
  K -->|hasil salah?| M[SCR07 Koreksi]
  K -->|selesai| H0
  K -->|foto ulang| E
  K2 -->|foto ulang| E
  N([Notifikasi Pengingat]) -->|rute highlight scan| H0
```

### 2.1 Perilaku Dashboard, Pengingat & Cuaca Opsional (`SCR12`)

* **Tandai ditangani & batalkan:** pada daftar Perlu perhatian (`SCR12`) atau pada `SCR06a`, pengguna dapat menandai scan berisiko tinggi sudah ditangani (`handled_at` terisi dan pengingat aktif otomatis diselesaikan). Item langsung hilang dari daftar prioritas dengan dukungan snackbar Batalkan.
* **Label lokasi atau bedeng:** pengguna dapat memilih lokasi yang tersedia maupun membuat lokasi baru pada `SCR04` dan `SCR06a`, lalu menyaring tampilan `SCR12` dan `SCR06` per lokasi.
* **Pengingat tindak lanjut:** sesudah pemindaian berisiko sedang atau tinggi, `SCR04` menawarkan pengingat lokal `1`, `3`, atau `7` hari. Mengetuk notifikasi langsung membuka `/home?highlight=<scanId>` dan menyorot kartu terkait di Beranda.
* **Cuaca opsional:** saat perangkat online atau cache berumur kurang dari 2 jam, `SCR12` menampilkan kartu risiko cuaca atau ajakan memilih lokasi. Pengguna bebas memakai deteksi lokasi kasar maupun pencarian kota manual secara setara. Saat offline tanpa cache, kartu cuaca disembunyikan tanpa pesan error.

## 3. Alur Koreksi Hasil (`SCR07` & `SCR10`)

```mermaid
flowchart LR
  A[SCR04 atau SCR06a] --> B[SCR07 Pilih Label Benar]
  B --> C{Pilihan Pengguna}
  C --> D[Salah Satu dari 10 Kelas]
  C --> E[Bukan Daun Tomat]
  C --> F[Tidak Tahu]
  D & E & F --> G[Catatan Opsional] --> H[Simpan Lokal dengan Badge Dikoreksi]
  H --> I[SCR06 Menu Ekspor] --> J[SCR10 Kemas ZIP & Bagikan]
```

## 4. Daftar State per Layar

| Layar | Nama State | Perilaku yang Ditampilkan |
| :--- | :--- | :--- |
| `SCR02` | Memuat model atau kamera | Indikator memuat tampil dan tombol ambil foto dinonaktifkan sementara |
| `SCR02` | Langsung, terdeteksi | Kotak, label bahasa Indonesia, persentase confidence, dan panel ringkas stabil (`FR04`) |
| `SCR02` | Langsung, kosong (`< 0.35`) | Panel menampilkan pesan `"Arahkan ke satu daun tomat, lebih dekat"` |
| `SCR02` | Langsung, banyak daun | Seluruh kotak lolos ambang digambar dan panel mengikuti prioritas penyakit (`FR09`) |
| `SCR02` | Izin ditolak (`SCR08`) | Penjelasan singkat, tombol buka pengaturan sistem, dan tombol pilih galeri |
| `SCR02` | Gangguan kamera | Pesan error kamera beserta tombol coba lagi |
| `SCR02` | Latar belakang / pindah tab | Inferensi berhenti total dan kamera dilepas (`FR03`) |
| `SCR04` | Memproses | Indikator progres di atas layar |
| `SCR04` | Yakin penyakit | Hasil utama beserta tombol Lihat penanganan dan tombol koreksi |
| `SCR04` | Kurang yakin | Maksimal 2 kemungkinan kelas beserta ajakan foto ulang dan tombol koreksi |
| `SCR04` | Tidak terdeteksi | Pesan `FR11`, tombol tips foto, tombol foto ulang, tanpa disimpan ke riwayat |
| `SCR04` | Sehat (`healthy`) | Pesan daun tampak sehat beserta tombol Tips perawatan menuju `SCR05` |
| `SCR04` | Error dekode berkas | Pesan gagal membaca foto beserta tombol kembali |
| `SCR06` | Riwayat kosong | Ilustrasi daun tomat beserta tombol ajakan mulai memindai |
| `SCR06` | Terisi data | Daftar urut terbaru, strip filter kelas dan lokasi, galeri, kalender, serta ukuran penyimpanan |
| `SCR06` | Filter kosong | Pesan belum ada riwayat untuk filter yang dipilih |
| `SCR10` | Belum ada koreksi | Tombol buat ZIP dinonaktifkan dengan keterangan singkat |
| `SCR10` | Mengemas atau gagal | Indikator pembuatan ZIP di isolate atau pesan kendala pembagian berkas |
| `SCR12` | Pengguna baru tanpa scan | Bagian statistik disembunyikan, Tips hari ini dan Aksi cepat tetap tampil |
| `SCR12` | Bebas risiko tinggi | Bagian Perlu perhatian menampilkan kartu status terjaga |
| `SCR12` | Cuaca offline tanpa cache | Kartu cuaca tidak dirender dan bebas pesan gangguan |
| `SCR12` | Cuaca gagal dengan cache lama | Menampilkan data cache terakhir beserta informasi waktu pembaruan |
| `SCR12` | Cuaca lokasi belum dipilih (online) | Kartu ajakan menampilkan dua tombol setara: Deteksi lokasi dan Pilih kota |
| `SCR12` | Izin lokasi atau notifikasi ditolak | Fitur tetap dapat dipakai lewat pilih kota manual tanpa dialog paksa berulang |

## 5. Kriteria Penerimaan (`AC01` hingga `AC20`)

| ID | Fitur | Kondisi & Hasil yang Diharapkan |
| :--- | :--- | :--- |
| `AC01` | Onboarding (`FR14`) | Saat aplikasi baru dipasang dan dibuka, `SCR01` tampil sekali lalu tidak muncul lagi pada pembukaan berikutnya |
| `AC02` | Pemindaian langsung (`FR02`) | Saat izin diberikan dan kamera diarahkan ke daun tomat, kotak deteksi, nama Indonesia, dan confidence tampil |
| `AC03` | Hemat daya (`FR03`) | Saat berpindah tab atau masuk latar belakang, inferensi langsung berhenti dan kamera dilepas |
| `AC04` | Stabilisasi panel (`FR04`) | Ketika kelas deteksi berubah cepat tiap frame, panel ringkas hanya berganti bila kelas baru dominan selama sekitar 1 detik |
| `AC05` | Tangkap foto (`FR05`, `FR16`) | Saat tombol ambil foto ditekan, foto dianalisis, hasil Yakin atau Kurang yakin otomatis tersimpan ke riwayat, dan `SCR04` terbuka |
| `AC06` | Galeri fallback (`FR06`) | Meskipun izin kamera ditolak, pengguna tetap dapat memilih gambar dari galeri dan menjalankan analisis |
| `AC07` | Tingkat hasil (`FR08`) | Skor tertinggi `0.70`, `0.50`, dan `0.20` masing masing menampilkan state Yakin, Kurang yakin, dan Tidak terdeteksi |
| `AC08` | Prioritas banyak kotak (`FR09`) | Jika terdeteksi `healthy` `0.90` bersama `early_blight` `0.50`, ringkasan utama menampilkan `early_blight` |
| `AC09` | Kurang yakin (`FR10`) | Pada status Kurang yakin, `SCR04` menampilkan maksimal 2 kandidat berbeda beserta ajakan memotret ulang |
| `AC10` | Tidak terdeteksi (`FR11`, `FR16`) | Bila seluruh skor di bawah `0.35`, pesan tidak menemukan daun tomat tampil dan tidak ada entri riwayat baru |
| `AC11` | Info penyakit (`FR12`, `FR13`) | Mengetuk kelas pada hasil atau ensiklopedia membuka `SCR05` berisi data lengkap dari `diseases.json` |
| `AC12` | Manajemen riwayat (`FR17`, `FR18`) | Filter menampilkan entri sesuai kelas dan penghapusan menghapus baris SQLite beserta berkas foto fisik |
| `AC13` | Koreksi hasil (`FR19`) | Penyimpanan koreksi di `SCR07` menandai entri terkait dengan status `Dikoreksi` |
| `AC14` | Ekspor koreksi (`FR20`) | Ketika terdapat minimal 1 koreksi, fitur ekspor membentuk ZIP berisi `feedback.json` plus gambar lalu membuka share sheet |
| `AC15` | Ensiklopedia (`FR21`) | Tab Ensiklopedia memuat seluruh 10 kondisi daun tomat dan terhubung ke `SCR05` |
| `AC16` | Ketahanan offline (`NFR01`) | Pada mode pesawat penuh, seluruh fitur pemindaian, riwayat, info, dan ekspor tetap berjalan normal tanpa pesan error |
| `AC17` | Pembaruan Beranda (`FR01`, `FR25`, `FR26`) | Kembali dari `SCR04` (`done`) atau menandai item ditangani langsung memperbarui ringkasan Beranda |
| `AC18` | Filter lokasi (`FR29`) | Pemilihan chip lokasi tertentu di `SCR12` menyaring penghitungan ringkasan dan tren khusus lokasi tersebut |
| `AC19` | Pengingat lokal (`FR30`) | Mengetuk notifikasi pengingat membuka `SCR12` dan menyorot kartu pemindaian terkait |
| `AC20` | Cuaca opsional (`FR31`) | Saat offline tanpa cache kartu tersembunyi; saat online dengan lokasi otomatis atau manual, kartu risiko dan atribusi OpenMeteo tampil |

## 6. Pemetaan Kebutuhan ke Layar

| Kebutuhan | Layar Terkait | Kebutuhan | Layar Terkait |
| :--- | :--- | :--- | :--- |
| `FR01` | `SCR12` | `FR17` | `SCR06`, `SCR06a` |
| `FR02` | `SCR02` | `FR18` | `SCR06`, `SCR06a` |
| `FR03` | `SCR02` | `FR19` | `SCR07` |
| `FR04` | `SCR02` | `FR20` | `SCR10` |
| `FR05` | `SCR02`, `SCR04` | `FR21` | `SCR09` |
| `FR06` | `SCR02`, `SCR04`, `SCR12` | `FR22` | `SCR08` |
| `FR07` | `SCR04` | `FR23` | `SCR02`, `SCR06`, `SCR09`, `SCR11`, `SCR12` |
| `FR08` | `SCR04` | `FR24` | `SCR11` |
| `FR09` | `SCR02`, `SCR04` | `FR25` | `SCR12` |
| `FR10` | `SCR04` | `FR26` | `SCR12`, `SCR06a`, `SCR06` |
| `FR11` | `SCR04` | `FR27` | `SCR12` |
| `FR12` | `SCR05` | `FR28` | `SCR12` |
| `FR13` | `SCR05` | `FR29` | `SCR04`, `SCR06`, `SCR06a`, `SCR12` |
| `FR14` | `SCR01` | `FR30` | `SCR04`, `SCR12` |
| `FR15` | `SCR02`, `SCR03` | `FR31` | `SCR12`, `SCR11` |
| `FR16` | `SCR04` | `FR32` | Peluncur Android |
