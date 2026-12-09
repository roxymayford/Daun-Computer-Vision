# DESIGN — tomasick

| Header | Isi |
|---|---|
| Tujuan | Acuan tunggal keputusan visual, token desain, komponen, dan tata letak layar tomasick |
| Status | final |
| Versi | 1.3 (2026-12-09) |
| Dirujuk | `PRD.md`, `USER-FLOWS.md`, `ARCHITECTURE.md`, `ML-INTEGRATION.md`, `DATA-MODEL.md`, `DISEASE-KNOWLEDGE.md`, `TECH-DECISIONS.md` |

## 1. Arah desain

Acuan visual diambil **hanya dari dua layar utama** (onboarding dan ringkasan/dashboard) pada UI kit referensi, mengabaikan antarmuka Pinterest dan rekomendasi lain di luar kartu utama. Yang diadopsi adalah gaya visual dan pola tata letaknya, bukan merek, aset, atau teks kalori.

Ciri gaya yang dipertahankan dari kedua layar utama acuan:

- Latar sand hangat bersih (`#F3EDE2`) dengan kartu putih bersudut membulat besar (`24`) dan kartu hero Bento Charcoal (`#1E1E1C`).
- Palet merek **Charcoal, Sand & Hot Pink**: Hot Pink (`#FF3D8B`) untuk aksi utama (`primary`) serta aksen di kartu gelap (`accentOnDark`), Soft Hot Pink (`#FFD8E8`) untuk kartu ringkasan serta penanda terpilih (`primaryContainer`), Charcoal (`#1E1E1C`) untuk teks/kontras utama & hero gelap, serta Sand (`#D8CBB3` / `#F3EDE2`) untuk pemisah, latar, dan keterangan di kartu gelap.
- Judul besar, tebal, dengan jarak baris rapat dan ikon sebaris di dalam judul.
- Kartu ringkasan Bento gelap dengan indikator progres melingkar (ring/donut) di sisi kanan.
- Callout chip berbentuk pil dengan garis putus-putus yang menunjuk titik objek pada foto hero.
- Tombol aksi utama berbentuk pil geser ("Mulai") di dasar layar onboarding.
- Navigasi bawah mengambang dengan tombol lingkaran menonjol di tengah untuk masuk ke layar scan.

Adaptasi untuk tomasick:

- Charcoal (`#1E1E1C`), Sand (`#D8CBB3` / `#F3EDE2`), dan Hot Pink (`#FF3D8B`): identitas visual merek, kartu ringkasan, dan aksi utama.
- Hijau sage (`healthy` / `healthyOnDark`): daun sehat, progres baik, dan status aman/risiko rendah (dipisahkan dari warna merek agar status sehat tetap jelas secara semantik).
- Merah tomat (`tomato` / `tomatoOnDark`): penyakit, peringatan ke penyuluh, dan aksi destruktif (makna semantik, bukan dekorasi).
- Amber (`amber`): hasil kurang yakin yang perlu foto ulang.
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

| Token | Hex | Pemakaian |
|---|---|---|
| `background` | `#F3EDE2` | Latar layar utama (Light Warm Sand) |
| `surface` | `#FFFFFF` | Kartu, bottom sheet, navigasi bawah |
| `surfaceMuted` | `#E7DEC9` | Chip netral, input catatan, pill nonaktif (Warm Sand) |
| `primary` | `#FF3D8B` | Tombol utama, FAB scan tengah aktif, pill terpilih (Hot Pink) |
| `primaryContainer` | `#FFD8E8` | Kartu KPI/ringkasan, chip terpilih, FAB nonaktif (Soft Hot Pink) |
| `onPrimary` | `#1E1E1C` | Teks dan ikon di atas `primary` (Charcoal) |
| `onPrimaryContainer` | `#1E1E1C` | Teks dan ikon di atas `primaryContainer` (Charcoal) |
| `accentOnDark` | `#FF3D8B` | Aksen highlight dan ikon di atas kartu gelap Bento (Hot Pink) |
| `ink` | `#1E1E1C` | Teks utama dan judul (Charcoal) |
| `inkMuted` | `#5C584F` | Teks sekunder, label keterangan |
| `inkFaint` | `#8E887B` | Placeholder, ikon nonaktif |
| `divider` | `#D8CBB3` | Garis pemisah tipis (Sand) |
| `healthy` | `#2E8555` | Status daun sehat, kotak deteksi sehat, bar sehat (Sage Emerald) |
| `healthyOnDark` | `#4CC38A` | Indikator sehat di atas kartu gelap Bento (Bright Sage Mint) |
| `healthyContainer` | `#DCF3E6` | Latar chip sehat, risiko rendah, banner semua aman |
| `onHealthy` | `#FFFFFF` | Teks dan ikon di atas `healthy` |
| `onHealthyContainer` | `#144329` | Teks dan ikon di atas `healthyContainer` |
| `tomato` | `#D93B26` | Penyakit, peringatan penyuluh, tombol hapus |
| `tomatoOnDark` | `#FF6B5B` | Indikator penyakit di atas kartu gelap Bento (Bright Coral-Red) |
| `tomatoContainer` | `#FFE1DA` | Latar chip penyakit dan kartu peringatan ke penyuluh |
| `onTomato` | `#FFFFFF` | Teks dan ikon di atas `tomato` |
| `onTomatoContainer` | `#5A1107` | Teks dan ikon di atas `tomatoContainer` |
| `amber` | `#F2A93B` | Status kurang yakin (`uncertain`) |
| `amberContainer` | `#FFF0D3` | Latar banner dan chip kurang yakin |
| `onAmber` | `#281800` | Teks dan ikon di atas `amber` dan `amberContainer` |
| `bentoDarkSurface` | `#1E1E1C` | Latar kartu hero Bento gelap (Charcoal) |
| `bentoDarkSurfaceElevated` | `#2D2D2A` | Latar ikon well dan track donut pada kartu Bento gelap |
| `bentoDarkOnSurface` | `#FFFFFF` | Teks utama di atas kartu Bento gelap |
| `bentoDarkOnSurfaceMuted` | `#D8CBB3` | Teks sekunder di atas kartu Bento gelap (Sand) |
| `barInactive` | `#D8CBB3` | Fill bar hari tidak terpilih di grafik tren (Sand) |
| `barTrack` | `#EDE5D6` | Latar jalur vertikal grafik tren (Light Sand) |

Warna kotak deteksi disinkronkan dengan `PRD.md` FR-08 dan `ML-INTEGRATION.md` §6:

| Status | Warna garis | Aturan skor |
|---|---|---|
| Sehat | `healthy` | `healthy` dengan skor `>= 0.65` (`tier_confident_min`) |
| Penyakit | `tomato` | Kelas penyakit dengan skor `>= 0.65` (`tier_confident_min`) |
| Kurang yakin | `amber` | Skor `0.35` sampai `< 0.65` (`tier_uncertain_min` .. `< tier_confident_min`) |

Aturan kontras dan semantik:

- Kontras teks normal minimal 4,5:1 (`onPrimary` di atas `primary`, `onPrimaryContainer` di atas `primaryContainer`, `onHealthyContainer` di atas `healthyContainer`, dan teks putih/gelap di atas `tomato` dan `amber`).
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
- **Bayangan:** kartu `0 2 8 rgba(0,0,0,0.04)`; navigasi bawah mengambang `0 8 24 rgba(0,0,0,0.08)`. Tidak ada bayangan atau blur di atas feed kamera.
- **Garis tepi:** kartu tidak memakai border; gunakan `divider` hanya sebagai pemisah bagian yang diperlukan.

### 3.4 Gerak

- Durasi transisi `200–300 ms` dengan kurva `easeOut`.
- Satu momen terarah di onboarding (`SCR-01`): callout chip muncul berurutan dengan jeda `80 ms` setelah gambar hero tampil.
- Perubahan kotak deteksi di kamera maksimal `120 ms`; tidak ada animasi dekoratif di layar scan demi hemat baterai dan CPU.
- Hormati pengaturan aksesibilitas sistem (`MediaQuery.disableAnimationsOf(context)`).

## 4. Komponen

| Komponen | Spesifikasi |
|---|---|
| Indikator segmen onboarding | Tiga garis segmen di kanan atas `SCR-01`; segmen aktif `primary`, sisanya `divider` |
| Judul display berikon sebaris | Teks `display` dengan satu ikon tomat dalam lingkaran `primary` sebaris dengan judul (mengadopsi pola ikon lingkaran di acuan) |
| Callout chip | Pil `surface`, teks `caption`, bayangan halus, rotasi ringan (±6°), garis putus-putus abu ke titik bulat kecil pada gambar hero |
| Tombol geser "Mulai" | Pil `surface` tinggi `56`, handle bulat `primary` dengan ikon panah ganda di kiri, label di tengah, ikon centang di kanan. Wajib menyediakan aksi tap dan `Semantics` untuk aksesibilitas |
| Header ringkasan | Tanpa avatar login/nama pengguna; judul layar di kiri (mis. "Beranda" atau "Riwayat scan"), tombol ikon bulat `surface` di kanan sesuai layar (ekspor ZIP dan hapus semua di `SCR-06`) |
| Kartu hero ringkasan | Latar `bentoDarkSurface`, radius `24`, judul `h2`, ring progres atau donut chart di kanan menunjukkan proporsi daun sehat (`healthyOnDark`) vs perlu dicek (`tomatoOnDark`) |
| Kartu statistik | Latar `surface` atau `primaryContainer`, radius `24`, ikon dalam lingkaran lembut, label `caption`, angka `numberL` + satuan kecil |
| Strip filter / minggu | Latar `surface` / `surfaceMuted`, baris pilihan/chip horizontal dengan item terpilih berupa pil `primary` (dipakai untuk filter kelas di `SCR-06` dan filter lokasi/bedeng di `SCR-12`) |
| Kartu entri scan | Latar `surface`, thumbnail daun membulat, nama kelas Indonesia, chip status (`healthyContainer`/`tomatoContainer`/`amberContainer`), badge kecil "Dikoreksi" (`primaryContainer`) bila `is_corrected = 1`, skor dan waktu |
| Nav bawah mengambang (4 tab + FAB) | Bar `surface` mengambang (radius `999`, tinggi `64`, padding bawah aman) sesuai `PRD.md` FR-23 dan `TECH-DECISIONS.md` ADR-06: kiri = `Beranda` (`SCR-12`, tab default) & `Riwayat` (`SCR-06`), tengah = **FAB Scan** (`SCR-02`), kanan = `Ensiklopedia` (`SCR-09`) & `Tentang` (`SCR-11`) |
| Kartu cuaca (`SCR-12`) | Latar `surface`, radius `24`, chip level risiko (`Rendah`/`Sedang`/`Tinggi`), label wajib "Perkiraan", nama lokasi aktif + tombol ganti lokasi (`WeatherLocationSheet` dengan opsi deteksi otomatis & pilih kota manual setara), chip penyakit terkait ke `SCR-05`, dan atribusi `Weather data by Open-Meteo.com` |
| FAB scan tengah | Lingkaran `primary` (aktif) / `primaryContainer` (nonaktif) diameter `64`, naik `16` dari bar navigasi bawah, ikon bingkai scan berwarna `onPrimary` / `onPrimaryContainer` |
| Kotak deteksi | Radius `8`; kotak utama/3 teratas bergaris `3 px` + chip label di sudut kiri atas (nama Indonesia + persen), kotak tambahan bergaris `1,5 px` tanpa label |
| Sheet hasil | Bottom sheet `surface` radius atas `28`, handle atas, hasil utama, bar/persen confidence, tombol utama "Lihat penanganan", tombol sekunder "Hasil salah?" |
| Banner ketidakpastian | Kartu `amberContainer` dengan ikon dan teks tindakan singkat (mis. "Hasil kurang yakin. Foto ulang lebih dekat dan cukup cahaya.") |
| Banner ke penyuluh | Kartu `tomatoContainer` dengan ikon peringatan untuk bagian "Kapan ke penyuluh" di `SCR-05` |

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
- Panel bawah mengambang (`surface`, radius `24`) di atas nav bawah: menampilkan hasil kelas dominan yang distabilkan (FR-04) atau state kosong ("Arahkan ke satu daun tomat, lebih dekat"), tombol pilih galeri di kiri (FR-06), dan tombol capture foto still di kanan/tengah (FR-05).

### `SCR-03` Tips foto (bottom sheet)
- Bottom sheet `surface` radius atas `28`.
- Berisi 4 kartu tips bergambar daun tomat (1 aturan per kartu: satu daun penuh di bingkai, jarak ±20–30 cm, cahaya cukup tidak membelakangi matahari, tahan stabil agar tidak blur).

### `SCR-04` Hasil (analisis foto diam)
- Bagian atas: foto diam hasil capture/galeri dengan semua kotak deteksi tergambar (FR-07).
- Bagian bawah: sheet `surface` radius atas `28` menampilkan state sesuai `USER-FLOWS.md` §4:
  - **Yakin (penyakit):** chip `tomatoContainer`, nama Indonesia + nama umum, persen keyakinan, tombol utama pil `primary` "Lihat penanganan" (-> `SCR-05`), tombol sekunder "Hasil salah?" (-> `SCR-07`).
  - **Yakin (`healthy`):** chip `healthyContainer`, pesan daun tampak sehat, tombol "Tips perawatan" (-> `SCR-05` `healthy`), tombol sekunder "Hasil salah?".
  - **Kurang yakin:** banner `amberContainer`, daftar maksimal 2 kelas kandidat (masing-masing bisa dibuka ke `SCR-05`), tombol utama "Foto ulang", tombol sekunder "Hasil salah?".
  - **Tidak terdeteksi:** ilustrasi daun tomat, pesan "Tidak menemukan daun tomat. Coba foto lebih dekat.", tombol tips (`SCR-03`) dan "Foto ulang" (tidak disimpan ke riwayat).
  - **Error / memproses:** indikator memuat atau pesan gagal baca foto + tombol kembali.

### `SCR-05` Info penyakit
- Latar `background`, app bar dengan tombol kembali.
- Kartu ringkas atas: nama Indonesia (`h1`), nama umum & patogen (`inkMuted`), chip keparahan (`tomatoContainer` / `amberContainer` / `healthyContainer`).
- Daftar kartu `surface` radius `24` untuk Gejala, Penyebab, Penanganan, dan Pencegahan (teks singkat dari `DISEASE-KNOWLEDGE.md` / `diseases.json`, tanpa merek atau dosis).
- Kartu peringatan `tomatoContainer` untuk "Kapan harus ke penyuluh".
- Kartu catatan kaki: sumber rujukan dan disclaimer bahwa info direview mandiri sebagai alat bantu, bukan pengganti penyuluh.

### `SCR-06` Riwayat (tab kiri dalam)
- Mengadaptasi layout ringkasan:
  - Header ("Riwayat scan") di kiri; tombol ikon bulat di kanan untuk Ekspor feedback (`SCR-10`) dan Hapus semua.
  - Kartu hero `bentoDarkSurface`: ringkasan scan + ring progres proporsi daun sehat (`healthyOnDark`) vs perlu dicek (`tomatoOnDark`).
  - Dua kartu statistik sejajar: `Total scan` dan `Perlu penanganan`.
  - Baris filter kelas berbentuk chip horizontal (plus chip "Perlu ditangani" dan filter lokasi bila dipilih) + ringkas total ukuran penyimpanan (FR-18).
  - Daftar kartu entri scan urut terbaru; setiap item membuka `SCR-06a`.
- Empty state: ilustrasi daun tomat (`empty_history.svg`) + tombol ajakan ke tab Scan.

### `SCR-06a` Detail riwayat
- Tata letak identik dengan `SCR-04` untuk foto & kotak deteksi tersimpan, ditambah tag lokasi/bedeng yang bisa diubah, badge/tombol "Tandai sudah ditangani" untuk severity Tinggi, badge "Dikoreksi" (bila ada feedback), tombol "Hasil salah?" (`SCR-07`), dan tombol hapus satu entri berwarna `tomato` (dengan dialog konfirmasi).

### `SCR-07` Feedback (bottom sheet)
- Bottom sheet `surface` radius atas `28`.
- Daftar pilihan berbentuk radio/chip: 10 kelas penyakit/sehat (nama Indonesia), "Bukan daun tomat", dan "Tidak tahu".
- Input catatan opsional (`surfaceMuted`, radius `16`, maks. 500 karakter).
- Tombol utama pil `primary` "Simpan koreksi".

### `SCR-08` Izin kamera ditolak (state pada `SCR-02`)
- Latar `background`, terpusat: ilustrasi daun tomat, judul singkat kebutuhan izin kamera, tombol utama pil `primary` "Buka pengaturan", dan tombol sekunder `surface` "Pilih dari galeri" agar analisis foto tetap berjalan (FR-22).

### `SCR-09` Ensiklopedia (tab kanan dalam)
- Header "Ensiklopedia penyakit".
- Daftar kartu `surface` untuk seluruh 10 kelas (`ML-INTEGRATION.md` §5) dengan thumbnail/ikon motif tomat, nama Indonesia, nama umum, dan chip tingkat keparahan. Tap membuka `SCR-05`.

### `SCR-10` Ekspor feedback
- Sheet/dialog konfirmasi sebelum ekspor: menampilkan jumlah item terkoreksi yang siap diekspor sebagai ZIP (`feedback.json` + foto), status pembuatan ZIP di isolate, lalu membuka share sheet Android. Jika belum ada feedback, tombol nonaktif dengan penjelasan singkat.

### `SCR-11` Tentang (tab kanan luar)
- Latar `background`, tanpa tombol kembali karena berada di tab shell navigasi.
- Kartu `surface` berisi nama app, versi aplikasi, `model_version` dari `app_config.json`, info mode offline-first & privasi cuaca (hanya lokasi kasar yang dikirim ke Open-Meteo), atribusi `Weather data by Open-Meteo.com`, disclaimer alat bantu, sumber dataset Roboflow (`tomato-leaf-diseases-0n4pp/tomato-n9beu` v4), dan atribusi lisensi termasuk `AGPL-3.0` (Ultralytics).

### `SCR-12` Beranda / Dashboard (tab kiri luar — default saat app dibuka)
- Strip filter lokasi/bedeng di atas (`Semua`, tiap lokasi, `Tanpa lokasi`), tampil bila ada minimal 1 lokasi tersimpan (memengaruhi section 1–5).
- Urutan 8 section dari atas ke bawah:
  1. **Ringkasan kesehatan tanaman**: kartu hero `bentoDarkSurface` dengan donut chart `fl_chart` proporsi daun sehat (`healthyOnDark`) vs perlu dicek (`tomatoOnDark`) + total scan.
  2. **Scan terakhir**: kartu `surface` dengan thumbnail, nama Indonesia + nama Inggris kecil, `SeverityBadge`, waktu scan relatif, aksi tap ke `SCR-06a` dan tombol "Lihat penanganan" ke `SCR-05`.
  3. **Perlu perhatian**: maks. 3 item scan `confident` dengan severity `tinggi` yang `handled_at == null`. Tiap item punya aksi "Tandai sudah ditangani" (bisa di-undo lewat snackbar) dan "Scan ulang" (`NavBranch.scan`). Link "Lihat semua" membuka `SCR-06` dengan filter Perlu ditangani. Bila kosong: kartu sage lembut (`healthyContainer`) "Tidak ada yang perlu ditangani". Bila user datang dari tap notifikasi pengingat (`/home?highlight=<scanId>`), scroll ke item dan sorot sementara.
  4. **Tren 7 hari**: kartu `surface` berisi bar chart `fl_chart` 7 hari terakhir (sehat vs perlu dicek) di zona waktu perangkat; hari kosong tetap tampil sebagai bar 0.
  5. **Penyakit paling sering**: maks. 3 penyakit non-healthy `confident` beserta jumlah kasus; tampil bila ada minimal 1 scan penyakit. Tap item membuka `SCR-05`.
  6. **Risiko cuaca (opsional, online saja)**: kartu `surface` hanya dirender saat data cuaca tersedia (online atau cache layak). Menampilkan level risiko (`Rendah`/`Sedang`/`Tinggi`), label wajib "Perkiraan", alasan singkat, nama lokasi/kota aktif + tombol ganti lokasi (`WeatherLocationSheet`), chip penyakit terkait ke `SCR-05`, dan atribusi `Weather data by Open-Meteo.com`. Jika lokasi belum dipilih dan perangkat online, tampilkan kartu ringkas dengan dua tombol setara: "Deteksi lokasi" dan "Pilih kota".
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
- Kontras tinggi di bawah sinar matahari lapangan: teks penting wajib memakai `ink` atau `onPrimary`, jangan memakai `inkFaint`.
- Tombol geser onboarding wajib menyediakan alternatif tap dan `Semantics` yang jelas untuk TalkBack.
- Seluruh label UI wajib memanggil teks dari `app_id.arb` (dan mengikuti `.agents/skills/humanizer/SKILL.md`).
- Overlay kotak deteksi digambar lewat `CustomPainter` di dalam `RepaintBoundary`; dilarang memakai `BackdropFilter`/blur atau bayangan berat di atas feed kamera agar FPS Poco M5 tetap terjaga (G-01).
- MVP hanya mendukung tema terang; token warna ditulis semantik agar dark mode dapat ditambahkan di rilis berikutnya tanpa mengubah struktur widget.

## 8. Do dan don't

| Do | Don't |
|---|---|
| Hanya tampilkan tomat dan daun tomat di semua aset | Memakai foto sayur/buah lain sebagai dekorasi atau placeholder |
| Gunakan `tomato` (`#D93B26`) khusus penyakit, peringatan, hapus | Memakai merah tomat untuk elemen dekoratif netral |
| Pertahankan palet Charcoal (`#1E1E1C`), Sand (`#D8CBB3`), dan Hot Pink (`#FF3D8B`) yang harmonis dengan ruang sand lega, serta token semantik `healthy` khusus daun sehat | Mencampur banyak warna aksen di luar sistem token atau memakai gradien mencolok |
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
