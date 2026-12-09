# DESIGN — tomasick

| Header | Isi |
|---|---|
| Tujuan | Acuan tunggal keputusan visual, token desain, komponen, dan tata letak layar tomasick |
| Status | final |
| Versi | 1.4 (2026-12-09) |
| Dirujuk | `PRD.md`, `USER-FLOWS.md`, `ARCHITECTURE.md`, `ML-INTEGRATION.md`, `DATA-MODEL.md`, `DISEASE-KNOWLEDGE.md`, `TECH-DECISIONS.md` |

## 1. Arah desain

Acuan visual diambil **hanya dari dua layar utama** (onboarding dan ringkasan/dashboard) pada UI kit referensi, mengabaikan antarmuka Pinterest dan rekomendasi lain di luar kartu utama. Yang diadopsi adalah gaya visual dan pola tata letaknya, bukan merek, aset, atau teks kalori.

Ciri gaya yang dipertahankan dari kedua layar utama acuan:

- Kanvas gelap editorial **Charcoal (`#1E1E1C`)** di seluruh layar, kartu, dialog, dan sheet dengan garis tepi tipis `sand.withAlpha(0x38)` (atau `0x47` pada bar/sheet/dialog mengambang) agar tetap tegas tanpa silau.
- Sistem warna **ketat hanya 3 token**:
  1. `charcoal` (`#1E1E1C`) — latar utama, permukaan kartu/sheet/dialog, serta teks dan ikon kontras di atas blok `sand` dan `hotPink`.
  2. `sand` (`#D8CBB3`) — teks utama, penanda sehat/aman, chip dan tombol terpilih, container statistik/aksi sekunder, serta hierarki redup lewat varian transparansi alfa.
  3. `hotPink` (`#FF3D8B`) — aksi utama (`FilledButton`, FAB Scan tengah aktif, fokus input), indikator penyakit berisiko tinggi, peringatan penyuluh, bar tren aktif, dan aksi destruktif.
- Judul besar, tebal (`Helvetica`), dengan jarak baris rapat dan ikon sebaris di dalam judul.
- Kartu ringkasan Bento gelap dengan indikator progres melingkar (ring/donut) `sand` vs `hotPink` di sisi kanan.
- Callout chip berbentuk pil `charcoal` berbingkai `sand` dengan garis putus-putus yang menunjuk titik objek pada foto hero.
- Tombol aksi utama berbentuk pil geser ("Mulai") di dasar layar onboarding.
- Navigasi bawah mengambang (`charcoal` berbingkai `sand.withAlpha(0x47)`) dengan tombol lingkaran menonjol di tengah untuk masuk ke layar scan.

Adaptasi untuk tomasick:

- Seluruh status semantik dipetakan secara eksklusif ke dalam 3 token tersebut (nol token warna di luar `charcoal`, `sand`, `hotPink`):
  - **Sehat / aman / selesai:** `sand` (berisi teks/ikon `charcoal`).
  - **Penyakit tinggi / peringatan ke penyuluh / hapus:** `hotPink` (berisi teks/ikon `charcoal`).
  - **Kurang yakin (`uncertain`) / risiko sedang / disclaimer:** `sand.withAlpha(0x2E)` dengan teks/ikon `sand`.
- Konten kalori, langkah kaki, dan air diganti menjadi deteksi penyakit tomat, riwayat scan lokal, dan panduan penanganan.

## 2. Aturan "hanya tomat" (prioritas tertinggi)

Di seluruh aplikasi, hanya tanaman dan daun tomat yang boleh terlihat sebagai materi visual merek dan antarmuka.

### 2.1 Hero onboarding (`SCR-01`)

- Gambar hero hanya menampilkan tanaman tomat (buah merah/hijau, daun, batang). Tidak ada sayur, buah, atau tanaman lain.
- Foto berupa cutout (latar transparan) yang menembus tepi bawah layar, dengan 2 sampai 3 daun tomat melayang di sudut kanan atas.
- Callout chip dengan garis putus-putus menunjuk titik pada daun atau buah. Teks callout memakai nama kelas nyata dari `ML-INTEGRATION.md` §5, misalnya `Sehat`, `Bercak kering`, dan `Hawar daun`.

### 2.2 Layar scan live (`SCR-02`)

- Mengikuti `PRD.md` FR-07 dan FR-09, seluruh kotak deteksi yang lolos threshold (`>= 0.35` / `tier_uncertain_min`) tetap digambar.
- Agar feed kamera tetap bersih saat banyak daun, chip label teks (nama kelas Indonesia + persentase) hanya ditampilkan pada kotak dominan (dan maksimal 3 skor tertinggi); kotak sisanya digambar garis tipis berwarna status tanpa label bertumpuk.
- Jika tidak ada deteksi `>= 0.35`, tampilkan panduan ikon daun tomat dengan teks "Arahkan ke satu daun tomat, lebih dekat".
- Di atas feed kamera tidak boleh ada dekorasi apa pun selain kontrol fungsional: tombol Tips (`SCR-03`), tombol Senter opsional, overlay bingkai panduan (FR-15), kotak deteksi, dan panel ringkas di bawah.

### 2.3 Semua elemen lain

- Ikon merek, ilustrasi empty state (`SCR-06`, `SCR-08`), dan contoh thumbnail hanya memakai motif tomat atau daun tomat.

## 3. Design tokens

### 3.1 Warna

`AppColors` (`lib/core/theme/app_colors.dart`) **hanya mendefinisikan 3 token warna** (`dart`: `charcoal`, `sand`, `hotPink`) — dilarang menambah token warna ke-4 atau menulis nilai hex mentah lain di `lib/`:

| Token | Hex | Pemakaian |
|---|---|---|
| `charcoal` | `#1E1E1C` | Latar seluruh layar, permukaan kartu/sheet/dialog, backdrop kamera, teks/ikon di atas `sand` dan `hotPink` |
| `sand` | `#D8CBB3` | Teks & ikon utama, penanda daun sehat & aman, pill terpilih, ikon well & container sekunder |
| `hotPink` | `#FF3D8B` | Tombol utama (`FilledButton`), FAB scan aktif, penyakit berisiko tinggi, peringatan ke penyuluh, fokus border, aksi destruktif |

Varian transparansi yang diturunkan langsung dari 3 token inti (`.withAlpha(...)`):

| Turunan alfa | Opasitas | Pemakaian |
|---|---|---|
| `sand.withAlpha(0xB8)` | ~72% | Teks sekunder, subjudul, caption redup, label tak terpilih, dot kurang yakin |
| `sand.withAlpha(0x73)` | ~45% | Placeholder, ikon nonaktif, garis bantu bingkai kamera |
| `sand.withAlpha(0x47)` | ~28% | Garis tepi bar navigasi mengambang, sheet, dialog, segmen onboarding & bar grafik tak terpilih |
| `sand.withAlpha(0x38)` | ~22% | Garis pemisah (`divider`) & border hairline `1 px` kartu di atas `charcoal` |
| `sand.withAlpha(0x2E)` | ~18% | Latar banner/chip status kurang yakin, keparahan rendah/sedang, disclaimer |
| `sand.withAlpha(0x1F)` | ~12% | Permukaan netral rendah (`surfaceMuted`), input catatan, ikon well, track grafik |
| `hotPink.withAlpha(0x1F)` | ~12% | Sorotan lembut kartu "Perlu perhatian" (dipadu border `2 px` `hotPink`) |
| `charcoal.withAlpha(0x66)` / `0x99` / `0xB8` | 40–72% | Bayangan kartu, bayangan nav bawah, scrim kontrol kamera |

Warna kotak deteksi disinkronkan dengan `PRD.md` FR-08 dan `ML-INTEGRATION.md` §6:

| Status | Warna kotak & chip | Aturan skor |
|---|---|---|
| Sehat | Garis & badge `sand`, teks chip `charcoal` | `healthy` dengan skor `>= 0.65` (`tier_confident_min`) |
| Penyakit | Garis & badge `hotPink`, teks chip `charcoal` | Kelas penyakit dengan skor `>= 0.65` (`tier_confident_min`) |
| Kurang yakin | Garis `sand.withAlpha(0xB8)`, chip `charcoal`, teks `sand` | Skor `0.35` sampai `< 0.65` (`tier_uncertain_min` .. `< tier_confident_min`) |

Aturan kontras dan semantik:

- Kontras terverifikasi WCAG AA+: `charcoal` di atas `sand` (`10,43:1`), `charcoal` di atas `hotPink` (`5,00:1`), `hotPink` di atas `charcoal` (`5,00:1`), dan `sand` di atas `charcoal` (`10,43:1`).
- **Dilarang keras** menaruh teks/ikon `hotPink` di atas `sand` (`2,08:1`) atau putih di atas `hotPink`; di atas blok `sand` maupun `hotPink`, teks dan ikon **selalu** `charcoal`.
- Warna tidak pernah menjadi satu-satunya penanda status; selalu sertakan ikon dan teks label.

### 3.2 Tipografi

- **Font:** `Helvetica` (satu keluarga font dengan varian Light `300`, Regular `400`, Oblique `400 italic`, Bold `700`, dan BoldOblique `700 italic`, dibundel offline di `assets/fonts/` sesuai NFR-01, dilarang mengunduh saat runtime).
- Teks memakai sentence case; hindari huruf kapital semua untuk label.
- Panjang baris isi teks dijaga di bawah 70 karakter pada layar ponsel.
- Wajib mendukung skala teks sistem melalui `MediaQuery.textScalerOf(context)` hingga 1,3x tanpa memotong konten (hindari `textScaleFactor` yang sudah deprecated).

| Gaya | Ukuran / tinggi baris | Berat | Pemakaian |
|---|---|---|---|
| `display` | 36 / 40 | 800 | Judul onboarding (letter spacing -0,6) |
| `h1` | 28 / 34 | 700 | Judul layar utama (letter spacing -0,4) |
| `h2` | 22 / 28 | 700 | Judul kartu hero ringkasan (letter spacing -0,3) |
| `title` | 18 / 24 | 600 | Judul kartu, subjudul bagian, sheet |
| `body` | 15 / 22 | 400 | Gejala, penanganan, pencegahan, isi teks |
| `caption` | 12 / 16 | 500 | Chip status, label tab, metadata waktu |
| `numberL` | 32 / 36 | 700 | Angka besar pada kartu statistik (letter spacing -0,5) |

### 3.3 Spasi, sudut, bayangan

- **Spasi:** kelipatan 4 (`4, 8, 12, 16, 20, 24, 32`). Padding horizontal layar `20`. Jarak antar kartu `12`.
- **Radius:** kartu utama `24`, kartu kecil/input `16`, bottom sheet sudut atas `28`, kotak deteksi `8`, chip dan tombol pil `999`. Tinggi tombol aksi utama `56`.
- **Bayangan:** kartu memakai `charcoal.withAlpha(0x66)` blur `8` offset `(0, 2)`; navigasi bawah mengambang memakai `charcoal.withAlpha(0x99)` blur `24` offset `(0, 8)`. Tidak ada bayangan atau blur di atas feed kamera.
- **Garis tepi:** karena kartu `charcoal` berdiri di atas latar `charcoal`, setiap kartu memakai border tipis seragam `Border.all(color: sand.withAlpha(0x38))` dan modal sheet / dialog / floating nav memakai `0x47`, dengan pemisah bagian `sand.withAlpha(0x38)`.

### 3.4 Gerak

- Durasi transisi `200–300 ms` dengan kurva `easeOut`.
- Satu momen terarah di onboarding (`SCR-01`): callout chip muncul berurutan dengan jeda `80 ms` setelah gambar hero tampil.
- Perubahan kotak deteksi di kamera maksimal `120 ms`; tidak ada animasi dekoratif di layar scan demi hemat baterai dan CPU.
- Hormati pengaturan aksesibilitas sistem (`MediaQuery.disableAnimationsOf(context)`).

## 4. Komponen

| Komponen | Spesifikasi |
|---|---|
| Indikator segmen onboarding | Tiga garis segmen di kanan atas `SCR-01`; segmen aktif `hotPink`, sisanya `sand.withAlpha(0x47)` |
| Judul display berikon sebaris | Teks `display` (`sand`) dengan satu ikon tomat dalam lingkaran `hotPink` berikon `charcoal` sebaris dengan judul |
| Callout chip | Pil `charcoal` berbingkai `sand.withAlpha(0x47)`, teks `caption` (`sand`), bayangan halus, rotasi ringan (±6°), garis putus-putus ke titik bulat pada gambar hero |
| Tombol geser "Mulai" | Pil `charcoal` berbingkai `sand.withAlpha(0x47)` tinggi `56`, handle bulat `hotPink` dengan ikon panah ganda `charcoal`, label `sand` di tengah, ikon centang di kanan. Wajib menyediakan aksi tap dan `Semantics` untuk aksesibilitas |
| Header ringkasan | Tanpa avatar login/nama pengguna; judul layar di kiri (mis. "Beranda" atau "Riwayat scan"), tombol ikon bulat `charcoal` berbingkai `sand.withAlpha(0x38)` di kanan sesuai layar (ekspor ZIP dan hapus semua di `SCR-06`) |
| Kartu hero ringkasan | Latar `charcoal` berbingkai `sand.withAlpha(0x38)`, radius `24`, judul `h2`, ring progres atau donut chart di kanan menunjukkan proporsi daun sehat (`sand`) vs perlu dicek (`hotPink`) di atas track `sand.withAlpha(0x1F)` |
| Kartu statistik | Latar `charcoal` (berbingkai `sand.withAlpha(0x38)`) atau `sand` (teks `charcoal`), radius `24`, ikon dalam lingkaran `sand.withAlpha(0x1F)` / `charcoal`, label `caption`, angka `numberL` |
| Strip filter / minggu | Chip `sand.withAlpha(0x1F)` saat nonaktif dan pil `sand` berlabel `charcoal` saat terpilih (dipakai untuk filter kelas di `SCR-06` dan filter lokasi/bedeng di `SCR-12`) |
| Kartu entri scan | Latar `charcoal` berbingkai `sand.withAlpha(0x38)`, thumbnail daun membulat, nama kelas Indonesia (`sand`), chip status (`sand` sehat / `hotPink` penyakit / `sand.withAlpha(0x2E)` kurang yakin), badge "Dikoreksi" (`sand` / teks `charcoal`) bila `is_corrected = 1`, skor dan waktu |
| Nav bawah mengambang (4 tab + FAB) | Bar `charcoal` mengambang berbingkai `sand.withAlpha(0x47)` (radius `999`, tinggi `64`, padding bawah aman) sesuai `PRD.md` FR-23 dan `TECH-DECISIONS.md` ADR-06: kiri = `Beranda` (`SCR-12`, tab default) & `Riwayat` (`SCR-06`), tengah = **FAB Scan** (`SCR-02`), kanan = `Ensiklopedia` (`SCR-09`) & `Tentang` (`SCR-11`) |
| Kartu cuaca (`SCR-12`) | Latar `charcoal` berbingkai `sand.withAlpha(0x38)`, radius `24`, chip level risiko (`sand` Rendah / `sand.withAlpha(0x2E)` Sedang / `hotPink` Tinggi), label wajib "Perkiraan", nama lokasi aktif + tombol ganti lokasi (`WeatherLocationSheet` dengan opsi deteksi otomatis & pilih kota manual setara), chip penyakit terkait ke `SCR-05`, dan atribusi `Weather data by Open-Meteo.com` |
| FAB scan tengah | Lingkaran `hotPink` (aktif) / `sand` (nonaktif) diameter `64`, naik `16` dari bar navigasi bawah, ikon bingkai scan berwarna `charcoal` |
| Kotak deteksi | Radius `8`; kotak utama/3 teratas bergaris `3 px` + chip label di sudut kiri atas (nama Indonesia + persen), kotak tambahan bergaris `1,5 px` tanpa label |
| Sheet hasil | Bottom sheet `charcoal` berbingkai `sand.withAlpha(0x47)` radius atas `28`, handle atas `sand.withAlpha(0x38)`, hasil utama, bar/persen confidence, tombol utama `hotPink` "Lihat penanganan", tombol sekunder "Hasil salah?" |
| Banner ketidakpastian | Kartu `sand.withAlpha(0x2E)` dengan ikon dan teks `sand` untuk tindakan singkat (mis. "Hasil kurang yakin. Foto ulang lebih dekat dan cukup cahaya.") |
| Banner ke penyuluh | Kartu `hotPink` dengan ikon dan teks `charcoal` untuk bagian "Kapan ke penyuluh" di `SCR-05` |

## 5. Blueprint layar (`SCR-01` sampai `SCR-12`)

Seluruh perilaku dan transisi layar merujuk `USER-FLOWS.md`.

### `SCR-01` Onboarding (3 slide)
- Bar atas: logo/ikon tomat tomasick di kiri, indikator 3 segmen di kanan.
- Tengah sampai bawah: judul `display` dengan ikon sebaris, gambar cutout tanaman tomat (hanya tomat) dengan callout chip beranimasi jeda `80 ms`.
- Slide 1: kenalan deteksi offline daun tomat; Slide 2: cara foto yang baik (1 daun, dekat, cahaya cukup, tidak blur); Slide 3: disclaimer "alat bantu, bukan diagnosis pasti".
- Dasar layar: tombol pil geser "Mulai" (dengan alternatif tap) yang memicu permintaan izin kamera lalu masuk ke `SCR-12` Beranda.

### `SCR-02` Scan (Kamera live — FAB tengah)
- Feed kamera layar penuh di balik overlay; tanpa tombol kembali (berada di shell navigasi utama).
- Bar atas mengambang: tombol `Tips foto` (`SCR-03`) dan tombol `Senter` opsional dalam lingkaran gelap semi-transparan agar kontras di luar ruangan.
- Tengah feed: bingkai panduan tipis (FR-15) dan kotak deteksi sesuai aturan §2.2.
- Panel bawah mengambang (`charcoal` berbingkai `sand.withAlpha(0x38)`, radius `24`) di atas nav bawah: menampilkan hasil kelas dominan yang distabilkan (FR-04) atau state kosong ("Arahkan ke satu daun tomat, lebih dekat"), tombol pilih galeri di kiri (FR-06), dan tombol capture foto still di kanan/tengah (FR-05).

### `SCR-03` Tips foto (bottom sheet)
- Bottom sheet `charcoal` berbingkai `sand.withAlpha(0x47)` radius atas `28`.
- Berisi 4 kartu tips bergambar daun tomat (1 aturan per kartu: satu daun penuh di bingkai, jarak ±20–30 cm, cahaya cukup tidak membelakangi matahari, tahan stabil agar tidak blur).

### `SCR-04` Hasil (analisis foto diam)
- Bagian atas: foto diam hasil capture/galeri dengan semua kotak deteksi tergambar (FR-07).
- Bagian bawah: sheet `charcoal` berbingkai `sand.withAlpha(0x47)` radius atas `28` menampilkan state sesuai `USER-FLOWS.md` §4:
  - **Yakin (penyakit):** chip `hotPink` (teks `charcoal`), nama Indonesia + nama umum, persen keyakinan, tombol utama pil `hotPink` "Lihat penanganan" (-> `SCR-05`), tombol sekunder "Hasil salah?" (-> `SCR-07`).
  - **Yakin (`healthy`):** chip `sand` (teks `charcoal`), pesan daun tampak sehat, tombol "Tips perawatan" (-> `SCR-05` `healthy`), tombol sekunder "Hasil salah?".
  - **Kurang yakin:** banner `sand.withAlpha(0x2E)`, daftar maksimal 2 kelas kandidat (masing-masing bisa dibuka ke `SCR-05`), tombol utama "Foto ulang", tombol sekunder "Hasil salah?".
  - **Tidak terdeteksi:** ilustrasi daun tomat, pesan "Tidak menemukan daun tomat. Coba foto lebih dekat.", tombol tips (`SCR-03`) dan "Foto ulang" (tidak disimpan ke riwayat).
  - **Error / memproses:** indikator memuat (`hotPink`) atau pesan gagal baca foto + tombol kembali.

### `SCR-05` Info penyakit
- Latar `charcoal`, app bar dengan tombol kembali.
- Kartu ringkas atas: nama Indonesia (`h1` `sand`), nama umum & patogen (`sand.withAlpha(0xB8)`), chip keparahan (`hotPink` tinggi / `sand.withAlpha(0x2E)` rendah-sedang / `sand` sehat).
- Daftar kartu `charcoal` berbingkai `sand.withAlpha(0x38)` radius `24` untuk Gejala, Penyebab, Penanganan, dan Pencegahan (teks singkat dari `DISEASE-KNOWLEDGE.md` / `diseases.json`, tanpa merek atau dosis).
- Kartu peringatan `hotPink` (teks & ikon `charcoal`) untuk "Kapan harus ke penyuluh".
- Kartu catatan kaki: sumber rujukan dan disclaimer bahwa info direview mandiri sebagai alat bantu, bukan pengganti penyuluh.

### `SCR-06` Riwayat (tab kiri dalam)
- Mengadaptasi layout ringkasan:
  - Header ("Riwayat scan") di kiri; tombol ikon bulat di kanan untuk Ekspor feedback (`SCR-10`) dan Hapus semua.
  - Kartu hero `charcoal` berbingkai `sand.withAlpha(0x38)`: ringkasan scan + ring progres proporsi daun sehat (`sand`) vs perlu dicek (`hotPink`).
  - Dua kartu statistik sejajar: `Total scan` dan `Perlu penanganan`.
  - Baris filter kelas berbentuk chip horizontal (plus chip "Perlu ditangani" dan filter lokasi bila dipilih) + ringkas total ukuran penyimpanan (FR-18).
  - Daftar kartu entri scan urut terbaru; setiap item membuka `SCR-06a`.
- Empty state: ilustrasi daun tomat (`empty_history.svg`) + tombol ajakan ke tab Scan.

### `SCR-06a` Detail riwayat
- Tata letak identik dengan `SCR-04` untuk foto & kotak deteksi tersimpan, ditambah tag lokasi/bedeng yang bisa diubah, badge/tombol "Tandai sudah ditangani" untuk severity Tinggi, badge "Dikoreksi" (bila ada feedback), tombol "Hasil salah?" (`SCR-07`), dan tombol hapus satu entri berwarna `hotPink` (dengan dialog konfirmasi).

### `SCR-07` Feedback (bottom sheet)
- Bottom sheet `charcoal` berbingkai `sand.withAlpha(0x47)` radius atas `28`.
- Daftar pilihan berbentuk radio/chip: 10 kelas penyakit/sehat (nama Indonesia), "Bukan daun tomat", dan "Tidak tahu" (`sand` terpilih / `sand.withAlpha(0x1F)` tak terpilih).
- Input catatan opsional (`sand.withAlpha(0x1F)`, radius `16`, maks. 500 karakter).
- Tombol utama pil `hotPink` "Simpan koreksi".

### `SCR-08` Izin kamera ditolak (state pada `SCR-02`)
- Latar `charcoal`, terpusat: ilustrasi daun tomat, judul singkat kebutuhan izin kamera, tombol utama pil `hotPink` "Buka pengaturan", dan tombol sekunder `sand` / `charcoal` "Pilih dari galeri" agar analisis foto tetap berjalan (FR-22).

### `SCR-09` Ensiklopedia (tab kanan dalam)
- Header "Ensiklopedia penyakit".
- Daftar kartu `charcoal` berbingkai `sand.withAlpha(0x38)` untuk seluruh 10 kelas (`ML-INTEGRATION.md` §5) dengan thumbnail/ikon motif tomat, nama Indonesia, nama umum, dan chip tingkat keparahan. Tap membuka `SCR-05`.

### `SCR-10` Ekspor feedback
- Sheet/dialog konfirmasi sebelum ekspor: menampilkan jumlah item terkoreksi yang siap diekspor sebagai ZIP (`feedback.json` + foto), status pembuatan ZIP di isolate, lalu membuka share sheet Android. Jika belum ada feedback, tombol nonaktif dengan penjelasan singkat.

### `SCR-11` Tentang (tab kanan luar)
- Latar `charcoal`, tanpa tombol kembali karena berada di tab shell navigasi.
- Kartu `charcoal` berbingkai `sand.withAlpha(0x38)` berisi nama app, versi aplikasi, `model_version` dari `app_config.json`, info mode offline-first & privasi cuaca (hanya lokasi kasar yang dikirim ke Open-Meteo), atribusi `Weather data by Open-Meteo.com`, disclaimer alat bantu (`sand.withAlpha(0x2E)`), sumber dataset Roboflow (`tomato-leaf-diseases-0n4pp/tomato-n9beu` v4), dan atribusi lisensi termasuk `AGPL-3.0` (Ultralytics).

### `SCR-12` Beranda / Dashboard (tab kiri luar — default saat app dibuka)
- Strip filter lokasi/bedeng di atas (`Semua`, tiap lokasi, `Tanpa lokasi`), tampil bila ada minimal 1 lokasi tersimpan (memengaruhi section 1–5).
- Urutan 8 section dari atas ke bawah:
  1. **Ringkasan kesehatan tanaman**: kartu hero `charcoal` berbingkai `sand.withAlpha(0x38)` dengan donut chart `fl_chart` proporsi daun sehat (`sand`) vs perlu dicek (`hotPink`) + total scan.
  2. **Scan terakhir**: kartu `charcoal` berbingkai `sand.withAlpha(0x38)` dengan thumbnail, nama Indonesia + nama Inggris kecil, `SeverityBadge`, waktu scan relatif, aksi tap ke `SCR-06a` dan tombol "Lihat penanganan" ke `SCR-05`.
  3. **Perlu perhatian**: maks. 3 item scan `confident` dengan severity `tinggi` yang `handled_at == null`. Tiap item punya aksi "Tandai sudah ditangani" (bisa di-undo lewat snackbar) dan "Scan ulang" (`NavBranch.scan`). Link "Lihat semua" membuka `SCR-06` dengan filter Perlu ditangani. Bila kosong: kartu `sand.withAlpha(0x1F)` dengan badge ikon `sand` "Tidak ada yang perlu ditangani". Bila user datang dari tap notifikasi pengingat (`/home?highlight=<scanId>`), scroll ke item dan sorot (`hotPink.withAlpha(0x1F)` + border `2 px` `hotPink`).
  4. **Tren 7 hari**: kartu `charcoal` berbingkai `sand.withAlpha(0x38)` berisi bar chart `fl_chart` 7 hari terakhir (`sand` sehat vs `hotPink` perlu dicek) di zona waktu perangkat; hari kosong tetap tampil sebagai bar 0.
  5. **Penyakit paling sering**: maks. 3 penyakit non-healthy `confident` beserta jumlah kasus; tampil bila ada minimal 1 scan penyakit. Tap item membuka `SCR-05`.
  6. **Risiko cuaca (opsional, online saja)**: kartu `charcoal` berbingkai `sand.withAlpha(0x38)` hanya dirender saat data cuaca tersedia (online atau cache layak). Menampilkan level risiko (`Rendah`/`Sedang`/`Tinggi`), label wajib "Perkiraan", alasan singkat, nama lokasi/kota aktif + tombol ganti lokasi (`WeatherLocationSheet`), chip penyakit terkait ke `SCR-05`, dan atribusi `Weather data by Open-Meteo.com`. Jika lokasi belum dipilih dan perangkat online, tampilkan kartu ringkas dengan dua tombol setara: "Deteksi lokasi" dan "Pilih kota".
  7. **Tips hari ini**: satu tips foto/perawatan yang stabil seharian berdasarkan `dayOfYear`.
  8. **Quick Action**: dua tombol sejajar **Scan** (pindah ke `SCR-02`) dan **Galeri** (buka Photo Picker lalu ke `SCR-04`).
- Empty state user baru (belum ada scan): ilustrasi daun tomat + teks "Belum ada scan. Coba foto daun pertamamu" + tombol Scan; section 1–5 disembunyikan, sedangkan Tips hari ini dan Quick Action tetap tampil.

## 6. Ikon dan gambar

- **Set ikon:** **Material Symbols / Icons Rounded** (`Icons.*_rounded` bawaan Flutter) dengan ketebalan garis seragam, agar tidak menambah dependency di luar `TECH-DECISIONS.md`. Ikon merek utama dan ikon launcher APK: karakter tomat pixel (`tomasick-icon`) sebagai adaptive icon (foreground + monochrome Android 13+) di atas latar `#F7F7F4`.
- **Foto & ilustrasi:** realistis, pencahayaan lembut, latar transparan untuk hero onboarding, tanpa buah/sayur selain tomat. Semua aset dibundel lokal di `assets/images/` dan `assets/icon/` (offline).

| Aset | Spesifikasi |
|---|---|
| `onboarding_hero_1.webp` | Cutout tanaman tomat (buah merah/hijau & daun), lebar 1080 px, < 150 KB |
| `onboarding_leaf_1..3.webp` | Daun tomat terpisah untuk elemen melayang |
| `onboarding_hero_2.webp`, `_3.webp` | Foto tanaman/daun tomat untuk slide panduan foto dan disclaimer |
| `empty_scan.svg`, `empty_history.svg` | Ilustrasi garis daun tomat |
| `assets/icon/icon_1024.png`, `ic_launcher_foreground.png`, `ic_launcher_monochrome.png` | Ikon app Tomasick adaptive + monochrome latar `#F7F7F4` (referensi preview di `docs/assets/icon_preview.png`, Play Console 512 px di `docs/assets/playstore_512.png`) |

## 7. Aksesibilitas dan performa

- Ukuran target sentuh minimal `48 x 48 dp` pada seluruh tombol, chip, dan item daftar.
- Kontras tinggi di bawah sinar matahari lapangan: teks penting wajib memakai `sand` di atas `charcoal`, atau `charcoal` di atas `sand` / `hotPink`; jangan memakai `sand.withAlpha(0x73)` untuk teks penting.
- Tombol geser onboarding wajib menyediakan alternatif tap dan `Semantics` yang jelas untuk TalkBack.
- Seluruh label UI wajib memanggil teks dari `app_id.arb` (dan mengikuti `.agents/skills/humanizer/SKILL.md`).
- Overlay kotak deteksi digambar lewat `CustomPainter` di dalam `RepaintBoundary`; dilarang memakai `BackdropFilter`/blur atau bayangan berat di atas feed kamera agar FPS Poco M5 tetap terjaga (G-01).
- UI memakai palet gelap-utama 3 warna (`Charcoal #1E1E1C`, `Sand #D8CBB3`, `Hot Pink #FF3D8B`) dengan aturan kontras ketat di §3.1.

## 8. Do dan don't

| Do | Don't |
|---|---|
| Hanya tampilkan tomat dan daun tomat di semua aset | Memakai foto sayur/buah lain sebagai dekorasi atau placeholder |
| Gunakan `hotPink` (`#FF3D8B`) untuk aksi utama, penyakit berisiko tinggi, peringatan ke penyuluh, dan aksi destruktif | Menaruh teks/ikon `hotPink` di atas `sand` atau menaruh teks putih di atas `hotPink` |
| Pertahankan secara ketat hanya 3 token `charcoal` (`#1E1E1C`), `sand` (`#D8CBB3`), dan `hotPink` (`#FF3D8B`) dengan border hairline `sand` pada kartu gelap | Menambah token warna ke-4, menulis hex mentah di `lib/features/`, atau memakai gradien mencolok |
| Gambar seluruh kotak deteksi daun tomat `>= 0.35`, label pada maks. 3 skor tertinggi | Membuang kotak deteksi yang lolos threshold atau memenuhi layar dengan 20 label teks bertumpuk |
| Gunakan sentence case, kalimat aktif, bahasa alami (`humanizer`) | Huruf kapital semua, teks error samar, atau label kaku seperti terjemahan mesin |

## 9. Panduan implementasi Flutter

Mengikuti struktur feature-first di `ARCHITECTURE.md` §2:

- `lib/core/theme/app_colors.dart`, `app_text_styles.dart`, `app_spacing.dart`, `app_theme.dart` (`ThemeData` Material 3 dibangun penuh dari token §3).
- `lib/core/widgets/`: widget bersama untuk komponen §4 (nav bawah mengambang, kartu hero ringkasan, kartu entri scan, chip status, tombol geser dengan alternatif tap).
- Dilarang menulis angka warna hex, ukuran teks, atau radius mentah di dalam file fitur (`lib/features/*/presentation/`); seluruhnya wajib mengambil dari token tema.
- Setiap task implementasi UI wajib membaca `docs/DESIGN.md` serta menerapkan skill **`ui-ux-pro-max`** (`--stack flutter` / `--domain ux`) dan **`taste-skill`**, serta skill **`humanizer`** untuk seluruh copy UI.

## 10. Open questions

| # | Pertanyaan | Status |
|---|---|---|
| 1 | Font final: Plus Jakarta Sans atau ganti? | Terjawab: **Helvetica** (`Light`, `Regular`, `Oblique`, `Bold`, `BoldOblique`) dibundel offline di `assets/fonts/` |
| 2 | Isi tab nav bawah final sesuai `USER-FLOWS.md`? | Terjawab: **4 tab + FAB** sesuai PRD FR-23 & ADR-06 rev. 2 (`Beranda`, `Riwayat`, FAB `Scan`, `Ensiklopedia`, `Tentang`) |
| 3 | Sapaan di header tanpa login? | Terjawab: **Judul umum** ("Riwayat scan") tanpa nama pengguna karena login/akun adalah non-goal |
| 4 | Tombol ambil foto di layar scan masuk MVP? | Terjawab: **Ya (Must)** sesuai PRD FR-05, berdampingan dengan pilih galeri (FR-06) |
| 5 | Sumber gambar hero onboarding? | Terjawab: **Foto sendiri atau stok berlisensi bebas royalti khusus tomat**, dibundel offline di `assets/images/` |
