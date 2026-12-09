# Sistem Desain Visual: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Acuan tunggal keputusan visual, token desain, komponen, dan tata letak 12 layar Tomasick |
| Status | Final |
| Versi | 1.4 (9 Desember 2026) |
| Dokumen Terkait | [PRD](PRD.md), [Alur Pengguna](USER-FLOWS.md), [Arsitektur](ARCHITECTURE.md), [Integrasi ML](ML-INTEGRATION.md), [Model Data](DATA-MODEL.md), [Basis Pengetahuan](DISEASE-KNOWLEDGE.md), [Keputusan Teknis](TECH-DECISIONS.md) |

## 1. Arah Desain

Gaya visual Tomasick mengadopsi prinsip tata letak editorial gelap dengan kartu Bento, tipografi tebal berjarak rapat, indikator progres donat, dan tombol geser bawah yang disesuaikan penuh untuk domain pertanian daun tomat.

Karakteristik utama yang diterapkan pada antarmuka:

* Kanvas gelap **Charcoal (`#1E1E1C`)** di seluruh layar, kartu, dialog, dan bottom sheet dengan garis tepi tipis `sand.withAlpha(0x38)` (atau `0x47` pada komponen mengambang) agar kontras tetap tegas tanpa menimbulkan silau di luar ruangan.
* Sistem warna **ketat hanya 3 token**:
  1. `charcoal` (`#1E1E1C`) sebagai latar utama, permukaan kartu atau sheet atau dialog, serta teks dan ikon kontras di atas blok `sand` dan `hotPink`.
  2. `sand` (`#D8CBB3`) sebagai warna teks utama, penanda daun sehat dan aman, pill terpilih, kontainer statistik sekunder, serta hierarki teks redup lewat turunan alfa.
  3. `hotPink` (`#FF3D8B`) sebagai penanda aksi utama (`FilledButton`, FAB Scan aktif, fokus input), indikator penyakit berisiko tinggi, peringatan ke penyuluh, batang tren aktif, dan aksi destruktif.
* Judul berukuran besar dengan keluarga font `Helvetica`, kerapatan baris terjaga, dan tata letak kartu Bento yang ringkas.
* Kartu ringkasan kesehatan di Beranda dan Riwayat menampilkan indikator cincin progres atau donut `sand` vs `hotPink`.
* Bilah navigasi bawah mengambang berbentuk pil gelap berbingkai tipis dengan tombol pemicu pemindaian menonjol di posisi tengah.

Pemetaan status semantik eksklusif ke dalam 3 token:

* **Sehat, aman, selesai:** `sand` dengan teks dan ikon `charcoal`.
* **Penyakit berisiko tinggi, peringatan ke penyuluh, aksi hapus:** `hotPink` dengan teks dan ikon `charcoal`.
* **Kurang yakin, keparahan rendah atau sedang, catatan disclaimer:** `sand.withAlpha(0x2E)` dengan teks dan ikon `sand`.

## 2. Aturan Visual Hanya Tomat

Di seluruh bagian aplikasi, hanya tanaman dan daun tomat yang boleh dipakai sebagai materi foto, ilustrasi, atau ikon merek.

### 2.1 Hero Onboarding (`SCR01`)

* Gambar hero dan ilustrasi hanya menampilkan tanaman serta daun tomat tanpa menyertakan komoditas buah atau sayur lain.
* Latar belakang foto terintegrasi dalam tata letak gulir vertikal dengan pengungkapan teks kata demi kata serta label penanda kelas nyata (`Sehat`, `Bercak kering`, `Hawar daun`).

### 2.2 Layar Pemindaian Langsung (`SCR02`)

* Seluruh kotak deteksi yang memenuhi ambang minimal (`>= 0.35`) tetap digambar di atas pratinjau kamera (`FR07`, `FR09`).
* Untuk menjaga keterbacaan ketika banyak daun terdeteksi bersamaan, chip label teks (nama Indonesia dan persentase) hanya tampil pada maksimal 3 kotak dengan skor tertinggi, sedangkan kotak lain digambar dengan garis tepi status tanpa label bertumpuk.
* Apabila belum ada objek memenuhi ambang `0.35`, tampilkan panduan singkat `"Arahkan ke satu daun tomat, lebih dekat"`.
* Area di atas umpan kamera bersih dari hiasan tambahan selain kontrol fungsional: tombol Tips Foto (`SCR03`), tombol Senter opsional, bingkai panduan (`FR15`), kotak deteksi, dan panel ringkas di bagian bawah.

### 2.3 Elemen Visual Lainnya

* Ikon merek utama, ilustrasi keadaan kosong (`SCR06`, `SCR08`), dan ikon daftar ensiklopedia konsisten memakai motif daun atau buah tomat.

## 3. Token Desain

### 3.1 Warna

`AppColors` (`lib/core/theme/app_colors.dart`) **hanya mendefinisikan 3 token warna** (`charcoal`, `sand`, `hotPink`) tanpa token keempat ataupun warna hex mentah di luar berkas tema.

| Token | Kode Hex | Pemakaian Utama |
| :--- | :--- | :--- |
| `charcoal` | `#1E1E1C` | Latar seluruh layar, permukaan kartu atau sheet atau dialog, backdrop kamera, teks dan ikon di atas blok `sand` dan `hotPink` |
| `sand` | `#D8CBB3` | Teks dan ikon utama, penanda daun sehat atau aman, pill terpilih, ikon well, serta kontainer aksi sekunder |
| `hotPink` | `#FF3D8B` | Tombol aksi utama (`FilledButton`), FAB scan aktif, penyakit berisiko tinggi, peringatan penyuluh, batas fokus, aksi hapus |

Turunan transparansi yang diturunkan langsung dari ketiga token inti:

| Turunan Alfa | Opasitas | Pemakaian |
| :--- | :--- | :--- |
| `sand.withAlpha(0xB8)` | Sekitar 72% | Teks sekunder, subjudul, caption redup, label tak terpilih, dot kurang yakin |
| `sand.withAlpha(0x73)` | Sekitar 45% | Placeholder input, ikon nonaktif, garis bantu bingkai kamera |
| `sand.withAlpha(0x47)` | Sekitar 28% | Garis tepi bilah navigasi mengambang, sheet, dialog, segmen onboarding, dan bar grafik tak terpilih |
| `sand.withAlpha(0x38)` | Sekitar 22% | Garis pemisah (`divider`) dan batas hairline `1 px` kartu di atas `charcoal` |
| `sand.withAlpha(0x2E)` | Sekitar 18% | Latar banner status kurang yakin, chip keparahan rendah atau sedang, dan kartu disclaimer |
| `sand.withAlpha(0x1F)` | Sekitar 12% | Permukaan netral redup (`surfaceMuted`), kotak isian catatan, latar ikon, dan trek grafik |
| `hotPink.withAlpha(0x1F)` | Sekitar 12% | Sorotan lembut kartu perlu perhatian yang dipadukan batas `2 px` `hotPink` |
| `charcoal.withAlpha(0x66)` / `0x99` / `0xB8` | 40% sampai 72% | Bayangan kartu, bayangan bilah navigasi bawah, dan scrim tombol kamera |

Pemetaan warna kotak deteksi diselaraskan dengan `FR08` dan kontrak ML:

| Status Deteksi | Gaya Kotak & Chip | Aturan Skor |
| :--- | :--- | :--- |
| Sehat | Garis serta badge `sand`, teks chip `charcoal` | Kelas `healthy` dengan skor `>= 0.65` (`tier_confident_min`) |
| Penyakit | Garis serta badge `hotPink`, teks chip `charcoal` | Kelas penyakit dengan skor `>= 0.65` (`tier_confident_min`) |
| Kurang yakin | Garis `sand.withAlpha(0xB8)`, latar chip `charcoal`, teks `sand` | Skor `0.35` sampai di bawah `0.65` (`tier_uncertain_min` sampai `< tier_confident_min`) |

Aturan aksesibilitas kontras:

* Rasio kontras terverifikasi memenuhi WCAG AA ke atas: `charcoal` di atas `sand` (`10.43:1`), `charcoal` di atas `hotPink` (`5.00:1`), `hotPink` di atas `charcoal` (`5.00:1`), dan `sand` di atas `charcoal` (`10.43:1`).
* Dilarang menempatkan teks atau ikon `hotPink` di atas permukaan `sand` (`2.08:1`) maupun teks putih di atas `hotPink`; di atas blok `sand` dan `hotPink`, warna teks dan ikon wajib selalu `charcoal`.
* Warna tidak pernah menjadi penanda tunggal status karena selalu didampingi ikon serta teks deskriptif.

### 3.2 Tipografi

* **Keluarga Font:** `Helvetica` dengan 5 varian lokal (`Light` 300, `Regular` 400, `Oblique` 400 miring, `Bold` 700, dan `BoldOblique` 700 miring) yang dibundel di `assets/fonts/` untuk bekerja penuh offline.
* Teks memakai sentence case yang wajar dan ringkas, menghindari huruf kapital penuh pada label tombol atau kartu.
* Panjang teks paragraf dijaga tetap nyaman dibaca pada layar ponsel tanpa terpotong saat skala teks sistem mencapai `1.3x` melalui `MediaQuery.textScalerOf(context)`.

| Gaya Teks | Ukuran / Tinggi Baris | Ketebalan | Pemakaian |
| :--- | :--- | :--- | :--- |
| `display` | `36 / 40` | 800 | Judul utama onboarding |
| `h1` | `28 / 34` | 700 | Judul layar utama |
| `h2` | `22 / 28` | 700 | Judul kartu ringkasan hero |
| `title` | `18 / 24` | 600 | Judul kartu, subjudul bagian, dan sheet |
| `body` | `15 / 22` | 400 | Deskripsi gejala, penanganan, pencegahan, serta isi kartu |
| `caption` | `12 / 16` | 500 | Chip status, label tab navigasi, dan metadata waktu |
| `numberL` | `32 / 36` | 700 | Angka statistik besar pada kartu KPI |

### 3.3 Spasi, Radius Sudut & Bayangan

* **Skala spasi:** kelipatan `4` (`4`, `8`, `12`, `16`, `20`, `24`, `32`). Padding horizontal standar layar `20`, jarak antar kartu `12`.
* **Radius sudut:** kartu utama `24`, kartu kecil atau input `16`, sudut atas bottom sheet `28`, kotak deteksi `8`, dan tombol atau chip pil `999`. Tinggi tombol aksi utama `56`.
* **Bayangan & batas:** kartu memakai `charcoal.withAlpha(0x66)` blur `8` dengan offset `(0, 2)` serta batas hairline `sand.withAlpha(0x38)`. Bilah navigasi mengambang memakai `charcoal.withAlpha(0x99)` blur `24` offset `(0, 8)` dan garis tepi `0x47`. Tidak ada efek blur berat di atas pratinjau kamera.

### 3.4 Animasi & Gerak

* Durasi transisi antarmuka berada di rentang `200` sampai `300 ms` menggunakan kurva `easeOut`.
* Pengungkapan intro pembuka saat aplikasi berjalan dan efek gulir kata demi kata di `SCR01` mengikuti preferensi aksesibilitas `MediaQuery.disableAnimationsOf(context)`.
* Perubahan kotak deteksi kamera berlangsung cepat di bawah `120 ms` tanpa animasi dekoratif demi efisiensi baterai dan stabilitas frame rate.

## 4. Spesifikasi Komponen Utama

| Komponen | Spesifikasi Visual & Perilaku |
| :--- | :--- |
| Indikator segmen onboarding | Tiga segmen progres pada bagian atas `SCR01`; segmen aktif `hotPink`, sisanya `sand.withAlpha(0x47)` |
| Tombol geser "Mulai" | Pil `charcoal` berbingkai `sand.withAlpha(0x47)` tinggi `56`, pegangan bulat `hotPink` dengan ikon `charcoal`, label `sand`, serta dukungan tap dan `Semantics` TalkBack |
| Kartu hero ringkasan | Latar `charcoal` berbingkai `sand.withAlpha(0x38)` radius `24`, dilengkapi grafik cincin atau donut proporsi daun sehat (`sand`) vs perlu dicek (`hotPink`) |
| Strip filter lokasi atau kelas | Chip `sand.withAlpha(0x1F)` saat nonaktif dan pil `sand` berlabel `charcoal` saat aktif |
| Kartu entri riwayat | Latar `charcoal` berbingkai `sand.withAlpha(0x38)`, thumbnail membulat, nama Indonesia, chip status, badge `Dikoreksi` bila ada feedback, serta skor dan waktu |
| Bilah navigasi bawah mengambang | Pil `charcoal` berbingkai `sand.withAlpha(0x47)` berisi 4 tab (`Beranda`, `Riwayat`, `Ensiklopedia`, `Tentang`) serta tombol FAB `Scan` diameter `64` di bagian tengah |
| Kartu cuaca (`SCR12`) | Latar `charcoal` berbingkai `sand.withAlpha(0x38)` dengan chip risiko, label `Perkiraan`, lokasi aktif, chip penyakit terkait, dan atribusi `Weather data by Open-Meteo.com` |
| Kotak deteksi kamera | Radius `8`; 3 kotak skor tertinggi bergaris `3 px` lengkap dengan label, kotak tambahan bergaris `1.5 px` tanpa label teks |
| Sheet hasil (`SCR04`) | Bottom sheet `charcoal` berbingkai `sand.withAlpha(0x47)` radius atas `28`, status tier, tombol utama `hotPink`, dan tombol koreksi |
| Banner ke penyuluh (`SCR05`) | Kartu `hotPink` dengan teks dan ikon `charcoal` untuk penekanan kondisi darurat |

## 5. Rancangan Layar (`SCR01` hingga `SCR12`)

Detail alur perpindahan dan aturan interaksi merujuk pada [Alur Pengguna](USER-FLOWS.md).

### `SCR01` Onboarding

* Mengusung pola cerita gulir vertikal dengan pengungkapan teks kata demi kata serta foto tanaman tomat asli (`onboarding_hero_1.jpg`, `_2.jpg`, `_3.jpg`) dan logo merek `AppLogoMark`.
* Memperkenalkan pemindaian offline, aturan jarak foto yang jelas, disclaimer alat bantu awal, serta tombol pil "Mulai" yang memicu izin kamera lalu masuk ke `SCR12`.

### `SCR02` Scan (Kamera Langsung)

* Menampilkan umpan kamera layar penuh di balik overlay kontrol fungsional.
* Kontrol atas mengambang terdiri atas tombol `Tips foto` (`SCR03`) dan tombol senter opsional.
* Bagian tengah menampilkan bingkai panduan tipis (`FR15`) dan kotak deteksi.
* Panel bawah mengambang memuat kelas dominan yang distabilkan (`FR04`), tombol galeri di sisi kiri, dan tombol ambil foto penuh.

### `SCR03` Tips Foto (Bottom Sheet)

* Bottom sheet berbingkai tipis berisi 4 kartu panduan memotret: satu daun penuh di bingkai, jarak sekitar `20` sampai `30 cm`, cahaya cukup tanpa melawan matahari, dan tangan stabil agar bebas blur.

### `SCR04` Hasil Analisis Foto Diam

* Bagian atas menampilkan foto diam lengkap dengan seluruh kotak deteksi dan tombol kembali yang bebas tumpang tindih dengan kotak.
* Bagian bawah berupa sheet dengan 5 state: Yakin penyakit (`hotPink`), Yakin sehat (`sand`), Kurang yakin (maksimal 2 kandidat beserta ajakan foto ulang), Tidak terdeteksi (ilustrasi daun tomat dan tombol tips foto, tidak masuk riwayat), serta state Memproses atau Error.
* Dilengkapi chip pilih lokasi atau bedeng serta kartu tawaran pengingat ulang untuk kasus sedang atau tinggi.

### `SCR05` Info Penyakit

* Menampilkan judul nama Indonesia, nama umum dan patogen, badge keparahan, kartu Gejala, Penyebab, Penanganan, Pencegahan, banner peringatan `hotPink` untuk Kapan ke penyuluh, serta catatan kaki sumber rujukan dan disclaimer.

### `SCR06` Riwayat Pemindaian

* Mengusung layout grid Bento yang memuat kartu hero donat ringkasan, dua kartu statistik KPI (`Total scan` dan `Perlu penanganan`), galeri foto geser bergaya kipas serta kalender pemindaian kustom, strip filter kelas atau lokasi, total penggunaan penyimpanan lokal, tombol ekspor ZIP, dan hapus semua.

### `SCR06a` Detail Riwayat

* Menampilkan ulang foto beserta kotak deteksi tersimpan, pemilihan lokasi bedeng, tombol tandai sudah ditangani untuk keparahan tinggi, badge `Dikoreksi`, tombol `Hasil salah?` (`SCR07`), serta tombol hapus entri tunggal.

### `SCR07` Koreksi Hasil (Bottom Sheet)

* Menyediakan daftar pilihan radio atau chip untuk seluruh 10 kelas kanonik, opsi bukan daun tomat, opsi tidak tahu, input catatan opsional maksimal 500 karakter, dan tombol utama `Simpan koreksi`.

### `SCR08` Izin Kamera Ditolak

* Menampilkan ilustrasi daun tomat, penjelasan mengapa izin kamera dibutuhkan untuk pemindaian langsung, tombol buka pengaturan sistem, dan tombol pilih dari galeri agar analisis foto tetap berjalan (`FR22`).

### `SCR09` Ensiklopedia Penyakit

* Memuat daftar lengkap 10 kondisi daun tomat lengkap dengan nama Indonesia, nama ilmiah atau umum, dan tingkat keparahan untuk membuka `SCR05` secara offline tanpa pemindaian.

### `SCR10` Ekspor Koreksi ZIP

* Menampilkan ringkasan jumlah data terkoreksi yang siap diekspor, proses pengemasan ZIP (`feedback.json` beserta foto) di background isolate, dan tombol bagikan lewat share sheet Android.

### `SCR11` Tentang Aplikasi

* Menampilkan logo aplikasi, versi build dinamis, versi model aktif dari `app_config.json`, identitas pembuat (nama, NIM, kelas, beserta foto yang dapat diperbesar), penjelasan privasi mode offline dan cuaca, lisensi `AGPL 3.0`, disclaimer, serta bagian visualisasi grafik EDA dan hyperparameter model `E4`.

### `SCR12` Beranda (Dashboard)

* Menampilkan strip filter lokasi bila terdapat lokasi tersimpan, diikuti delapan bagian berurutan: Ringkasan kesehatan tanaman (donut `fl_chart`), Scan terakhir, Perlu perhatian (dengan aksi tandai ditangani dan batalkan), Tren 7 hari (grafik batang `fl_chart`), Penyakit paling sering, Risiko cuaca opsional (`OpenMeteo`), Tips hari ini, dan Aksi cepat (`Scan` dan `Galeri`).
* Saat riwayat masih kosong, menampilkan ajakan memotret daun pertama disertai Tips hari ini dan Aksi cepat.

## 6. Ikon & Aset Media

* **Ikon UI:** menggunakan `Icons.*_rounded` bawaan Flutter tanpa tambahan pustaka ikon pihak ketiga.
* **Ikon Aplikasi:** karakter tomat piksel (`tomasick-icon`) dikonfigurasi sebagai adaptive icon (foreground dan monochrome Android 13 ke atas) dengan latar `#F7F7F4`.

| Kelompok Aset | Spesifikasi |
| :--- | :--- |
| `assets/images/onboarding_hero_1.jpg`, `_2.jpg`, `_3.jpg` | Foto tanaman dan daun tomat asli yang dibundel offline untuk onboarding |
| `assets/images/creator_avatar.jpg`, `creator_photo_full.jpg` | Foto pembuat aplikasi pada layar Tentang |
| `assets/images/ml/*.png` | Empat grafik evaluasi dan kurva pelatihan model `E4` untuk layar Tentang |
| `assets/icon/icon_1024.png`, `ic_launcher_foreground.png`, `ic_launcher_monochrome.png` | Aset peluncur Tomasick beserta pratinjau pada `docs/assets/icon_preview.png` dan `docs/assets/playstore_512.png` |
| `assets/fonts/Helvetica*.ttf` | Lima berkas font Helvetica (Light, Regular, Oblique, Bold, BoldOblique) |

## 7. Aksesibilitas & Performa

* Ukuran area sentuh minimal `48 x 48 dp` pada seluruh tombol, chip, dan item daftar.
* Seluruh string antarmuka bersumber terpusat dari `lib/app/l10n/app_id.arb` dengan bahasa Indonesia yang alami dan lugas.
* Gambar kotak deteksi di kamera menggunakan `CustomPainter` di dalam `RepaintBoundary` tanpa efek blur berat agar performa perangkat Poco M5 tetap terjaga (`G01`).

## 8. Panduan Do & Don't

| Praktik yang Dianjurkan | Hal yang Dilarang |
| :--- | :--- |
| Hanya menampilkan tomat dan daun tomat di seluruh media visual | Memasang foto sayur atau buah selain tomat sebagai dekorasi |
| Memakai `hotPink` (`#FF3D8B`) untuk aksi utama, keparahan tinggi, peringatan penyuluh, dan hapus | Menaruh teks `hotPink` di atas `sand` atau teks putih di atas `hotPink` |
| Mempertahankan ketat tepat 3 token (`charcoal`, `sand`, `hotPink`) dengan batas hairline `sand` | Menambah token warna keempat atau menulis kode hex mentah di `lib/features/` |
| Menggambar seluruh kotak deteksi `>= 0.35` dan menampilkan label maksimal 3 kotak skor tertinggi | Menyembunyikan kotak lolos ambang atau menumpuk 20 label teks di layar |
| Menulis label berbahasa Indonesia alami dengan sentence case | Memakai huruf kapital semua atau teks pesan error yang kaku |
