# PRD: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Sumber kebenaran kebutuhan produk aplikasi Tomasick |
| Status | Final |
| Versi | 1.2 (9 Desember 2026) |
| Dokumen Terkait | [README Monorepo](../../README.md), [Tabel Eksperimen ML](../../ml/docs/experiments.md) |

> Apabila terdapat perbedaan detail antar dokumen, spesifikasi dalam PRD menjadi acuan utama.

## 1. Latar Belakang & Masalah

* Penyakit daun tomat (bercak bakteri, bercak kering, hawar daun, virus mosaik, virus keriting kuning, dan serangan tungau) menurunkan hasil panen secara signifikan karena petani sering terlambat atau keliru mengenali gejala awal.
* Akses ke penyuluh pertanian terbatas dan jaringan seluler di lahan sering tidak stabil, sehingga solusi berbasis server cloud tidak dapat diandalkan di lapangan.
* Model deteksi objek YOLO26n untuk 10 kelas daun tomat telah dilatih dan diekspor ke format LiteRT (`best.tflite`, ukuran `2.69 MB`). Diperlukan aplikasi Android yang menjalankan model tersebut secara **utama offline** di perangkat serta memberi panduan tindakan praktis kepada pengguna.
* Konteks pengembangan adalah proyek tugas mata kuliah Citra Digital yang didistribusikan dalam bentuk APK rilis universal.

## 2. Target Pengguna & Skenario

| Persona | Kebutuhan | Skenario Penggunaan |
| :--- | :--- | :--- |
| Petani tomat | Mengetahui jenis penyakit beserta langkah penanganan secara cepat | Berada di kebun dengan sinyal lemah atau mati, memakai ponsel kelas menengah di bawah cahaya matahari |
| Penghobi / kebun rumah | Memeriksa daun tomat yang tampak mencurigakan | Memotret daun di halaman rumah atau memilih foto lama dari galeri ponsel |
| Mahasiswa / penguji tugas | Mendemonstrasikan deteksi citra langsung di perangkat | Menjalankan pemindaian kamera langsung serta memeriksa kotak deteksi dan skor keyakinan |

## 3. Tujuan & Metrik Keberhasilan

| ID | Metrik | Target | Cara Ukur |
| :--- | :--- | :--- | :--- |
| `G01` | Kecepatan inferensi kamera langsung di Poco M5 | Minimal 8 FPS (dibatasi maksimal 10 FPS) | Uji performa (`TCP1`) |
| `G02` | Latensi analisis foto diam (kamera atau galeri) | Maksimal 1 detik sejak foto tersedia hingga hasil tampil | Uji performa (`TCP2`) |
| `G03` | Waktu mulai dingin hingga kamera siap | Maksimal 3 detik | Uji performa (`TCP3`) |
| `G04` | Pemindaian kamera langsung selama 10 menit | Stabil tanpa penurunan di bawah 5 FPS dan bebas crash | Uji performa (`TCP4`) |
| `G05` | Kualitas model pada split `test` | `mAP50 >= 0.90` (`best.tflite` `E4` mencapai `0.9526` pada `merged_test` dan `0.9995` pada `v4_test`) | Validasi Ultralytics |
| `G06` | Akurasi kelas utama pada set foto lapangan (50 sampai 100 foto) | Minimal 70% | Uji kualitas model (`TCM4`) |
| `G07` | Paritas model `.tflite` terhadap `.pt` | Selisih `mAP50 <= 0.03` (`E4` hanya berselisih `0.0054`) | Dokumen Integrasi ML |
| `G08` | Ukuran berkas APK rilis universal | Maksimal 80 MiB (`v1.2.1` berukuran `68.3 MiB`) | Verifikasi APK di CI |

## 4. Cakupan Produk

Fitur utama mencakup Dashboard Beranda ringkasan kebun, pemindaian kamera langsung dengan kotak deteksi, analisis foto diam dari tangkapan kamera dan galeri, ensiklopedia serta detail penanganan penyakit, klasifikasi ketidakpastian tiga tingkat, panduan memotret daun, riwayat pemindaian lokal dengan label lokasi atau bedeng, pengingat tindak lanjut lokal, koreksi hasil beserta ekspor ZIP manual, serta kartu perkiraan risiko cuaca opsional saat terhubung ke internet.

### Di Luar Cakupan (Ditunda)

| Fitur Ditunda | Alasan |
| :--- | :--- |
| Segmentasi kontur daun | Memerlukan anotasi poligon dan model varian segmentasi |
| Model penyaring khusus daun bukan tomat | Sudah ditangani sebagian lewat sampel negatif `E4`; penyaring terpisah masuk backlog |
| Akun pengguna, login, sinkronisasi cloud, atau unggah otomatis | Seluruh data tersimpan lokal di ponsel tanpa server backend |
| Notifikasi server berbasis FCM untuk peringatan cuaca | Membutuhkan infrastruktur server backend |
| Prediksi penyakit berbasis ML dari data cuaca | Kartu cuaca hanya memakai aturan ambang heuristik berlabel `Perkiraan` |
| Antarmuka bahasa Inggris | Versi awal fokus bahasa Indonesia lewat berkas ARB yang siap diperluas |
| Pembaruan model otomatis dari internet | Aplikasi utama offline sehingga model dibundel langsung di APK |
| Platform iOS | Target distribusi hanya perangkat Android |
| Rekomendasi merek dagang atau dosis pestisida | Hanya mencantumkan nama bahan aktif umum dan rujukan ke penyuluh |

## 5. Kebutuhan Fungsional

| ID | Kebutuhan | Prioritas |
| :--- | :--- | :--- |
| `FR01` | Aplikasi langsung membuka Dashboard Beranda setelah alur onboarding pertama selesai | Must |
| `FR02` | Pemindaian langsung menampilkan pratinjau kamera dengan kotak deteksi, nama kelas bahasa Indonesia, dan nilai keyakinan | Must |
| `FR03` | Inferensi kamera langsung dibatasi maksimal 10 FPS dan otomatis berhenti ketika layar kamera tidak aktif atau aplikasi masuk latar belakang | Must |
| `FR04` | Panel ringkas kamera langsung menampilkan kelas dominan yang distabilkan selama jendela sekitar 1 detik terakhir | Must |
| `FR05` | Tombol ambil foto menangkap gambar penuh lalu menjalankan analisis foto diam | Must |
| `FR06` | Pengguna dapat memilih foto dari galeri ponsel untuk dianalisis dengan alur yang sama | Must |
| `FR07` | Layar hasil menampilkan foto beserta seluruh kotak deteksi dan ringkasan kondisi daun | Must |
| `FR08` | Tiga tingkat hasil berdasar skor: Yakin (`>= 0.65`), Kurang yakin (`0.35` sampai di bawah `0.65`), dan Tidak terdeteksi (`< 0.35`) yang dibaca dari satu berkas konfigurasi | Must |
| `FR09` | Ringkasan banyak kotak menjadikan kelas skor tertinggi sebagai hasil utama, serta memprioritaskan penyakit di atas sehat bila skor penyakit memenuhi ambang Kurang yakin | Must |
| `FR10` | Status Kurang yakin menampilkan maksimal 2 kelas kandidat tertinggi beserta ajakan memotret ulang | Must |
| `FR11` | Status Tidak terdeteksi menampilkan pesan agar pengguna memotret lebih dekat dan membuka tips foto | Must |
| `FR12` | Layar info penyakit memuat nama Indonesia, nama umum, gejala, penyebab, tingkat risiko, penanganan, pencegahan, kapan ke penyuluh, dan sumber rujukan | Must |
| `FR13` | Seluruh konten penyakit dibaca offline dari `assets/data/diseases.json` dengan satu entri tiap kelas termasuk `healthy` | Must |
| `FR14` | Layar onboarding tampil sekali saat pemakaian awal untuk menjelaskan cara foto, disclaimer alat bantu, serta permintaan izin kamera | Must |
| `FR15` | Bingkai panduan dan tombol tips foto tersedia langsung di layar kamera maupun hasil | Must |
| `FR16` | Hasil tangkapan kamera dan galeri otomatis tersimpan ke riwayat lokal, kecuali status Tidak terdeteksi | Must |
| `FR17` | Layar riwayat menampilkan daftar pemindaian (thumbnail, kelas, keyakinan, waktu), filter per kelas, dan halaman detail | Must |
| `FR18` | Pengguna dapat menghapus satu riwayat atau seluruh riwayat dengan dialog konfirmasi serta melihat total pemakaian penyimpanan | Must |
| `FR19` | Fitur koreksi hasil pada layar hasil dan detail riwayat menyediakan pilihan 10 kelas, bukan daun tomat, tidak tahu, dan catatan opsional | Must |
| `FR20` | Ekspor koreksi manual mengemas berkas ZIP berisi foto dan JSON lalu membagikannya lewat share sheet Android | Should |
| `FR21` | Tab ensiklopedia menampilkan daftar lengkap 10 kondisi daun tomat yang dapat dibuka tanpa memindai | Should |
| `FR22` | Ketika izin kamera ditolak, aplikasi menampilkan penjelasan, tombol buka pengaturan sistem, dan jalur alternatif pilih galeri | Must |
| `FR23` | Navigasi bawah terdiri atas 4 tab dan 1 tombol aksi tengah: Beranda, Riwayat, Scan, Ensiklopedia, dan Tentang | Must |
| `FR24` | Layar Tentang menampilkan versi aplikasi, versi model, identitas pembuat, disclaimer, lisensi, ringkasan EDA, sumber dataset, dan info privasi cuaca | Could |
| `FR25` | Dashboard Beranda (`SCR12`) memuat ringkasan sehat vs perlu dicek, pemindaian terakhir, daftar perlu perhatian, penyakit tersering, aksi cepat, dan tampilan kosong | Must |
| `FR26` | Pemindaian berisiko tinggi dapat ditandai sudah ditangani (`handled_at`), langsung hilang dari daftar perlu perhatian dengan opsi batalkan, dan sinkron di detail riwayat | Must |
| `FR27` | Tren 7 hari menampilkan diagram batang harian kondisi sehat vs perlu dicek di zona waktu perangkat | Should |
| `FR28` | Tips hari ini menampilkan satu tips foto atau perawatan yang berganti secara deterministik setiap hari dari aset lokal | Should |
| `FR29` | Pengguna dapat menandai lokasi atau bedeng pada pemindaian serta memfilter ringkasan Beranda dan Riwayat per lokasi | Should |
| `FR30` | Pengingat tindak lanjut lokal menjadwalkan notifikasi dalam 1, 3, atau 7 hari dan menyorot item terkait saat dibuka dari notifikasi | Should |
| `FR31` | Kartu risiko cuaca opsional saat online (`OpenMeteo`, cache 2 jam, label `Perkiraan`) mendukung deteksi lokasi kasar atau pilih kota manual dan tersembunyi tanpa pesan error bila offline | Should |
| `FR32` | Ikon aplikasi kustom adaptive serta monochrome Android 13 ke atas tampil dengan nama peluncur `Tomasick` | Must |

## 6. Kebutuhan Non Fungsional

| ID | Kebutuhan | Prioritas |
| :--- | :--- | :--- |
| `NFR01` | Utama offline dengan mode online opsional: seluruh fitur inti berjalan tanpa internet; jaringan hanya dipakai untuk kartu cuaca opsional tanpa memblokir alur bila offline | Must |
| `NFR02` | Izin kamera wajib untuk pemindaian langsung, galeri memakai Photo Picker tanpa izin baca penyimpanan, sedangkan izin lokasi kasar dan notifikasi bersifat opsional saat fitur dipakai | Must |
| `NFR03` | Performa berjalan lancar sesuai target `G01` sampai `G04` pada perangkat uji Poco M5 | Must |
| `NFR04` | Mendukung minimal Android 7.0 (`minSdk 24`) hingga `compileSdk 37` | Must |
| `NFR05` | APK rilis universal (`armeabi-v7a` dan `arm64-v8a`) berukuran maksimal 80 MiB dan ditandatangani dengan sertifikat rilis persisten | Must |
| `NFR06` | Bahasa antarmuka menggunakan bahasa Indonesia yang seluruh teksnya dikelola lewat berkas lokalisasi ARB | Must |
| `NFR07` | Inferensi model tidak boleh memblokir UI thread agar antarmuka tetap responsif | Must |
| `NFR08` | Foto riwayat dikompresi dengan sisi terpanjang maksimal 1280 px pada kualitas JPEG 85 beserta thumbnail 256 px | Must |
| `NFR09` | Seluruh foto dan data riwayat tersimpan di direktori privat aplikasi; hanya koordinat kasar atau nama kota yang dikirim bila pengguna mengaktifkan cuaca | Must |
| `NFR10` | Nilai ambang keyakinan, batas FPS, dan lokasi berkas model dikelola terpusat pada satu berkas konfigurasi JSON | Must |
| `NFR11` | Aplikasi tetap stabil saat rotasi layar, perpindahan latar depan ke latar belakang, atau kamera dipakai aplikasi lain | Must |
| `NFR12` | Penjelasan penyakit disusun singkat, lugas untuk pengguna awam, dan dilengkapi sumber rujukan | Must |

## 7. Asumsi, Risiko & Dependensi

| Jenis | Rincian | Mitigasi |
| :--- | :--- | :--- |
| Asumsi | Plugin `ultralytics_yolo` mendukung format output `(1, 300, 6)` dan metadata tertanam YOLO26 | Menyiapkan fallback parser manual via `tflite_flutter` bila diperlukan |
| Risiko | Perbedaan domain foto studio dataset terhadap kamera ponsel di kebun nyata | Pelatihan ulang `E4` dengan 17.936 gambar gabungan, upsampling 3x foto lapangan, dan fitur koreksi pengguna |
| Risiko | Daun selain tomat berpotensi terdeteksi pada kondisi tertentu | Penyertaan 1.070 sampel negatif PlantDoc di `E4` menekan FPR ke `5.83%` pada `conf=0.65`, disertai panduan foto |
| Risiko | Lisensi `AGPL 3.0` pada pustaka dan model Ultralytics | Sesuai untuk proyek akademik dan dicantumkan eksplisit pada layar Tentang |
| Risiko | Konten agronomi dirangkum mandiri oleh pemilik proyek dari rujukan publik | Pencantuman disclaimer alat bantu awal di onboarding, detail penyakit, dan Tentang, serta rujukan ke penyuluh lokal |
| Dependensi | Berkas model `ml/models/flutter/best.tflite` dan `labels.txt` | Telah disalin ke `tomasick/assets/models/` dan divalidasi lewat uji unit |
| Dependensi | Set uji lapangan 50 sampai 100 foto independen | Dikumpulkan dan dilabeli oleh pemilik proyek untuk kalibrasi rilis (`T7.1`) |

## 8. Pertanyaan Terbuka & Status Keputusan

| Nomor | Pertanyaan | Status Keputusan |
| :--- | :--- | :--- |
| 1 | Jumlah kelas dan penanganan daun bukan tomat | Terjawab: 10 kelas kanonik termasuk `healthy`, diperkuat 1.070 sampel negatif PlantDoc pada dataset `E4` |
| 2 | Kebijakan offline vs online | Terjawab: utama offline; akses internet opsional hanya untuk kartu perkiraan cuaca |
| 3 | Mekanisme penyimpanan umpan balik | Terjawab: tersimpan lokal di SQLite dengan ekspor ZIP manual |
| 4 | Dukungan sumber gambar | Terjawab: tangkapan kamera langsung dan pemilihan dari galeri |
| 5 | Minimum versi Android & ukuran APK | Terjawab: `minSdk 24` dengan APK universal maksimal 80 MiB |
| 6 | Bahasa antarmuka | Terjawab: bahasa Indonesia terstruktur via `flutter_localizations` dan ARB |
| 7 | Pengumpul set uji lapangan | Terjawab: dikumpulkan dan dilabeli oleh pemilik proyek secara terpisah dari data latih |
| 8 | Verifikasi materi penyakit | Terjawab: dirangkum mandiri dari pedoman universitas dan penyuluhan publik dengan disclaimer resmi |
