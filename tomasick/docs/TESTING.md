# Strategi & Kasus Pengujian: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Cakupan pengujian otomatis, kasus uji per kebutuhan, uji performa perangkat, kualitas model, dan daftar periksa rilis |
| Status | Final |
| Versi | 1.2 (9 Desember 2026) |
| Dokumen Terkait | [PRD](PRD.md), [Alur Pengguna](USER-FLOWS.md), [Integrasi ML](ML-INTEGRATION.md), [Model Data](DATA-MODEL.md) |

## 1. Tingkatan Pengujian

| Level | Cakupan | Perangkat / Alat | Lingkungan Eksekusi |
| :--- | :--- | :--- | :--- |
| Unit | Logika domain (`ResultSummarizer`, `LiveStabilizer`, `DashboardSummary`, `WeatherRiskEvaluator`), parser konfigurasi dan `diseases.json`, serta migrasi database | `flutter_test`, `mocktail` | Lokal (`flutter test -j 1`) |
| Widget | Seluruh layar dengan provider di override untuk memverifikasi state kosong, memuat, error, serta aksesibilitas skala teks | `flutter_test` | Lokal (`flutter test -j 1`) |
| Integration | Alur menyeluruh di perangkat fisik, paritas model, dan transaksi database nyata | `integration_test` | Poco M5 via USB |
| Manual | Uji performa termal, variasi kondisi cahaya lapangan, rotasi, dan mode pesawat | Daftar periksa bagian 5 dan 6 | Poco M5 |

Prinsip isolasi: plugin native `ultralytics_yolo` tidak dipanggil langsung di unit atau widget test karena `DetectorRepository` digantikan fake berbasis daftar `Detection`.

## 2. Daftar Kasus Uji Fungsional (`TC01` hingga `TC40`)

| ID | Kebutuhan | Level | Skenario Singkat | Kriteria Lulus |
| :--- | :--- | :--- | :--- | :--- |
| `TC01` | `FR01`, `FR23` | Widget | Jalankan aplikasi dengan `onboarding_done=true` | Rute awal ke `/home`, bilah bawah menampilkan 4 tab dan FAB Scan |
| `TC02` | `FR02` | Integration | Arahkan kamera ke citra daun tomat | Kotak deteksi, label bahasa Indonesia, dan skor confidence tampil |
| `TC03` | `FR03` | Integration | Aktifkan layar Scan lalu pindah ke tab lain atau home | Callback deteksi berhenti dan kamera dilepas |
| `TC04` | `FR03` | Integration | Hitung frekuensi callback selama 10 detik | Rata rata callback maksimal `10` kali per detik |
| `TC05` | `FR04` | Unit | Beri aliran deteksi yang berganti kelas tiap frame ke `LiveStabilizer` | Output hanya berubah bila kelas baru unggul dominan di jendela 1 detik |
| `TC06` | `FR05`, `FR16` | Integration | Ambil foto penuh lewat tombol capture | Layar `SCR04` tampil beserta 1 baris baru di tabel `scans` dan berkas gambar |
| `TC07` | `FR06` | Integration | Pilih foto acuan dari galeri | Layar `SCR04` tampil dengan hasil analisis |
| `TC08` | `FR07` | Widget | Buka `SCR04` dengan 3 deteksi tiruan | Ketiga kotak deteksi digambar sesuai koordinat |
| `TC09` | `FR08` | Unit | Uji skor `0.70`, `0.65`, `0.64`, `0.35`, dan `0.34` | Menghasilkan `confident`, `confident`, `uncertain`, `uncertain`, lalu `notDetected` |
| `TC10` | `FR09` | Unit | Gabungan `healthy` `0.90` dan `early_blight` `0.50` | Hasil utama memilih `early_blight` |
| `TC11` | `FR09` | Unit | Gabungan `healthy` `0.90` dan `early_blight` `0.30` | Hasil utama memilih `healthy` karena `0.30` di bawah ambang minimal |
| `TC12` | `FR10` | Unit & Widget | Tiga kelas berbeda berada pada tier kurang yakin | Kandidat menampilkan maksimal 2 kelas tertinggi beserta ajakan foto ulang |
| `TC13` | `FR11`, `FR16` | Unit & Integration | Analisis foto tanpa daun tomat | Pesan tidak menemukan daun tomat tampil dan tidak disimpan ke riwayat |
| `TC14` | `FR12` | Widget | Buka `SCR05` untuk seluruh kelas | Seluruh bagian gejala, penanganan, dan sumber rujukan tampil |
| `TC15` | `FR13` | Unit | Validasi isi `diseases.json` terhadap `labels.txt` | Tepat 10 entri dengan urutan `class_id` identik dan minimal 1 sumber |
| `TC16` | `FR14` | Widget | Pemasangan baru lalu selesaikan onboarding | Onboarding tidak tampil lagi saat aplikasi dibuka ulang |
| `TC17` | `FR15` | Widget | Ketuk tombol tips foto di `SCR02` | Bottom sheet `SCR03` terbuka |
| `TC18` | `FR17` | Widget & Integration | Simpan 5 entri lalu filter kelas `early_blight` | Hanya entri `early_blight` yang tampil terurut terbaru |
| `TC19` | `FR18` | Integration | Hapus satu entri lalu hapus semua entri | Baris database beserta berkas foto terhapus dan ukuran kembali nol |
| `TC20` | `FR19` | Integration | Simpan koreksi `not_tomato` dari `SCR04` lalu sunting di `SCR06a` | Baris `feedback` tercatat, `is_corrected=1`, sunting memperbarui baris tanpa duplikasi |
| `TC21` | `FR22` | Integration | Tolak izin kamera | State `SCR08` tampil, galeri tetap aktif, dan tombol buka pengaturan berfungsi |
| `TC22` | `NFR01` | Manual | Aktifkan mode pesawat lalu jalankan seluruh fitur inti | Seluruh alur berjalan mulus dan kartu cuaca tersembunyi tanpa error |
| `TC23` | `NFR10`, `ADR07` | Unit | Validasi parameter `app_config.json` | Nilai `tier_uncertain_min < tier_confident_min` dan sesuai ambang plugin |
| `TC24` | `DATA MODEL` | Unit | Pengujian migrasi skema database | Migrasi antar versi lulus tanpa kehilangan data |
| `TC25` | `NFR11` | Manual | Rotasi layar, pindah ke latar belakang, atau buka aplikasi kamera lain | Aplikasi stabil dan pratinjau kamera pulih saat kembali |
| `TC26` | `FR20` | Unit & Widget | Uji `ExportService` dan `ExportFeedbackScreen` | Berkas ZIP memuat `feedback.json` valid beserta berkas foto |
| `TC27` | `FR21` | Widget | Buka tab Ensiklopedia `SCR09` | Seluruh 10 kelas daun tomat terdaftar dan dapat dibuka |
| `TC28` | `FR24` | Widget | Buka tab Tentang `SCR11` | Versi aplikasi, versi model, pembuat, lisensi, dan bukti EDA tampil |
| `TC29` | `FR01`, `FR23` | Widget | Navigasi seluruh 5 cabang dan uji layar sempit `360 dp` pada `textScaler 1.3x` | Rute awal `/home`, FAB ke Scan, seluruh tab berpindah tanpa overflow |
| `TC30` | `FR03` | Unit | Ganti `activeNavBranchProvider` antar kelima cabang | Kamera aktif hanya saat `NavBranch.scan` terpilih |
| `TC31` | `FR25`, `FR27` | Unit | Uji `DashboardSummary.fromScans` dengan data campuran lintas hari | Rasio sehat sinkron dengan riwayat, daftar perhatian tepat, tren 7 hari akurat |
| `TC32` | `FR25`, `FR26` | Widget | Render `DashboardScreen` untuk state kosong, terisi, dan aksi tandai ditangani | Statistik tersembunyi saat kosong dan item hilang instan saat ditandai |
| `TC33` | `DATA MODEL` | Unit | Isi database v1 (3 scan, deteksi, koreksi) lalu migrasikan ke v2 | Data lama utuh, kolom baru bernilai `NULL`, aturan FK berjalan benar |
| `TC34` | `FR01`, `FR25` | Widget | Keluar dari `ResultScreen` via tombol kembali (`done`) vs Foto ulang (`retake`) | `done` menuju `/home`, sedangkan `retake` kembali ke layar Scan |
| `TC35` | `FR28` | Unit | Uji pemilihan tips harian pada hari sama vs hari berikutnya | Tips stabil sepanjang hari yang sama dan berganti keesokan harinya |
| `TC36` | `FR29` | Unit & Widget | CRUD `LocationRepository`, hapus lokasi terpakai, dan filter Beranda | Nama lokasi unik, hapus mengubah scan menjadi tanpa lokasi |
| `TC37` | `FR30` | Unit & Widget | Jadwalkan pengingat, batalkan otomatis saat ditangani, dan tap payload sorot | Jadwal dibuat atau dibatalkan sesuai aksi, Beranda menyorot item target |
| `TC38` | `FR31` | Unit | Uji `WeatherRiskEvaluator` pada batas RH 75/85 dan hujan 0/1/2 hari | Menghasilkan level Tinggi, Sedang, dan Rendah sesuai ambang |
| `TC39` | `FR31` | Unit | Uji `OpenMeteoWeatherRepository` untuk cache segar, timeout, HTTP 429, dan offline | Cache segar tidak memicu request dan kondisi gagal tidak melempar pengecualian |
| `TC40` | `FR31` | Widget | Render `WeatherRiskCard` (terisi dan kosong) serta `WeatherLocationSheet` | Atribusi OpenMeteo beserta label Perkiraan tampil dan mode lokasi setara |

## 3. Uji Performa pada Perangkat Poco M5

| ID | Metrik | Prosedur Uji | Kriteria Lulus |
| :--- | :--- | :--- | :--- |
| `TCP1` | FPS kamera langsung | Catat rata rata FPS selama 60 detik saat mengarah ke daun | Minimal 8 FPS (`G01`) |
| `TCP2` | Latensi foto diam | Ukur selisih waktu mulai `predict` hingga hasil tampil pada 20 foto | Median maksimal 1 detik (`G02`) |
| `TCP3` | Cold start aplikasi | Buka aplikasi dari kondisi tertutup 5 kali hingga kamera siap | Median maksimal 3 detik (`G03`) |
| `TCP4` | Ketahanan termal | Pemindaian langsung 10 menit sambil memantau FPS dan suhu baterai via `adb` | FPS tetap di atas 5 dan bebas crash (`G04`) |
| `TCP5` | Pemakaian memori | Catat metrik `adb shell dumpsys meminfo` saat kamera aktif | Tercatat sebagai profil perangkat |
| `TCP6` | Konsumsi baterai | Catat penurunan persentase baterai selama 10 menit pemindaian langsung | Tercatat sebagai profil perangkat |
| `TCP7` | Perbandingan delegate | Bandingkan FPS dan latensi antara CPU XNNPACK vs GPU | Pilih mode paling stabil dan cepat di `ML-INTEGRATION` |

## 4. Uji Kualitas Model

| ID | Data Uji | Metrik | Kriteria Lulus |
| :--- | :--- | :--- | :--- |
| `TCM1` | Split `test` gabungan (`555` gambar) & `v4/test` (`100` gambar) | `mAP50` `best.tflite` | Minimal `0.90` (`G05`); hasil `E4` mencapai `0.9526` (`merged_test`) dan `0.9995` (`v4_test`) |
| `TCM2` | Split `test` gabungan | Selisih `mAP50` `.tflite` dibanding `.pt` | Maksimal `0.03` (`G07`); hasil `E4` hanya berselisih `0.0054` lebih rendah |
| `TCM3` | 20 foto paritas | Kesesuaian kelas utama Python vs Android | Minimal `19` dari `20` foto identik dengan selisih skor maksimal `0.05` |
| `TCM4` | Set foto lapangan 50 sampai 100 foto berlabel | Akurasi kelas utama sesudah aturan prioritas `FR09` | Minimal `70%` (`G06`) |
| `TCM5` | Set foto lapangan | Sapuan ambang confidence `0.30` sampai `0.70` | Memilih nilai optimal untuk `app_config.json` |
| `TCM6` | 10 sampai 20 foto daun selain tomat (cabai, terong) | Persentase jatuh ke Tidak terdeteksi atau Kurang yakin | Dicatat sebagai bahan evaluasi penyaring domain |

## 5. Matriks Kondisi Cahaya & Sudut Pemotretan (Manual)

| Faktor Uji | Variasi Pengambilan | Hal yang Dicatat |
| :--- | :--- | :--- |
| Pencahayaan | Matahari terik, teduh, mendung, dalam ruangan, sore hari | Tingkat keyakinan dan ketepatan kelas |
| Jarak kamera | Sekitar `10 cm`, `30 cm`, dan `60 cm` | Keterbacaan bercak kecil pada daun |
| Sudut potret | Tegak lurus, miring 45 derajat, sisi bawah daun | Stabilitas kotak deteksi |
| Latar belakang | Daun menempel di tanaman vs daun dipetik di telapak tangan atau tanah | Kemunculan deteksi palsu |
| Gerakan tangan | Tangan sedikit bergerak saat mengambil gambar | Efektivitas panduan tips foto |

## 6. Daftar Periksa Rilis APK

* [x] Seluruh unit test, widget test, dan uji migrasi skema berjalan di lokal (`flutter analyze` bersih dan `dart format` rapi).
* [ ] Pengujian performa perangkat nyata (`TCP1` sampai `TCP4`) dan set lapangan (`TCM3`, `TCM4`) selesai dicatat.
* [x] Build rilis APK universal ARM (`armeabi-v7a` dan `arm64-v8a`) berukuran di bawah 80 MiB dibangun melalui GitHub Actions (`build #21` berukuran `68.3 MiB`).
* [x] APK ditandatangani dengan sertifikat rilis persisten dari GitHub Actions Secrets (`CN=tomasick`) tanpa menyimpan kredensial di repository.
* [x] Verifikasi manifest izin otomatis di CI: `CAMERA` wajib, izin fitur `M6` terkendali, bebas `READ_EXTERNAL_STORAGE`, bebas `READ_MEDIA_IMAGES`, dan bebas `SCHEDULE_EXACT_ALARM`.
* [x] Ikon adaptive dan monochrome `Tomasick` aktif bersama dukungan `minSdk 24` dan pembaruan menimpa instalasi lama.
* [x] Identitas pembuat, `model_version`, versi build dinamis, bukti EDA, lisensi `AGPL 3.0`, info privasi cuaca, dan atribusi `Weather data by Open-Meteo.com` tampil pada layar Tentang (`SCR11`).
* [x] Berkas `assets/data/diseases.json` tersinkronisasi dengan `labels.txt` serta disclaimer tampil jelas.
* [ ] Verifikasi akhir mode pesawat dan mode online di perangkat uji Poco M5 selesai seluruhnya.
