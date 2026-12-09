# Basis Pengetahuan Penyakit Daun Tomat: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Konten referensi penyakit tiap kelas sebagai sumber berkas `assets/data/diseases.json` |
| Status | Final |
| Versi | 1.1 (9 Desember 2026) |
| Dokumen Terkait | [Integrasi ML](ML-INTEGRATION.md) bagian 5 (peta label), [Model Data](DATA-MODEL.md) bagian 4 (skema JSON) |

> **Catatan:** Materi pada dokumen ini dirangkum dari rujukan pertanian publik dan ditinjau mandiri oleh penulis untuk keperluan tugas Citra Digital. Hasil aplikasi merupakan alat bantu pengenalan awal, bukan diagnosis pasti. Saran pengendalian kimia hanya mencantumkan nama bahan aktif umum tanpa merek atau takaran dosis; pengguna dianjurkan membaca label kemasan resmi serta berkonsultasi dengan penyuluh pertanian.

## Sumber Rujukan

| ID | Sumber | URL |
| :--- | :--- | :--- |
| `S01` | University of Minnesota Extension: penyakit daun tomat (`early blight`, `septoria`, `late blight`, `bacterial spot`, `leaf mold`) | `https://extension.umn.edu/` |
| `S02` | UC IPM: Tomato Pest Management Guidelines | `https://ipm.ucanr.edu/agriculture/tomato/` |
| `S03` | Cornell Vegetable MD Online: Disease Factsheets | `https://www.vegetables.cornell.edu/pest-management/disease-factsheets/` |
| `S04` | PlantVillage (Penn State): Tomato Information | `https://plantvillage.psu.edu/topics/tomato/infos` |
| `S05` | Wisconsin Horticulture: Septoria Leaf Spot | `https://hort.extension.wisc.edu/articles/septoria-leaf-spot/` |
| `S06` | Balitsa / Kementan (pedoman PHT OPT tomat dan virus kuning keriting) beserta UC IPM TYLCV | `https://ipm.ucanr.edu/agriculture/tomato/` |

## Catatan Umum pada Semua Entri

* Hasil pemeriksaan aplikasi bersifat perkiraan awal, bukan diagnosis laboratorium pasti.
* Apabila gejala menyebar luas atau meragukan, segera hubungi penyuluh pertanian setempat (BPP).

## 0. `bacterial_spot` (Bercak bakteri)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Bacterial spot |
| Penyebab | Bakteri *Xanthomonas* spp. yang menyebar lewat percikan air hujan, alat pangkas, tangan pekerja, dan benih terinfeksi |
| Keparahan | Sedang sampai tinggi terutama pada cuaca hangat dan basah |
| Gejala | Bercak kecil (`< 3 mm`) berwarna cokelat kehitaman, sering dikelilingi lingkaran kuning; bagian tengah bercak dapat berlubang, lalu daun menguning dan rontok |
| Penanganan | Pangkas dan buang daun bergejala; hindari bekerja saat tajuk tanaman basah; bersihkan alat pertanian; penyemprotan bahan aktif tembaga dapat membantu menekan penyebaran sesuai anjuran penyuluh |
| Pencegahan | Gunakan benih atau bibit sehat; lakukan rotasi tanaman 2 sampai 3 musim dengan tanaman selain famili Solanaceae; siram di pangkal batang dan jaga jarak tanam |
| Ke penyuluh bila | Bercak mulai muncul pada buah atau menyebar cepat ke banyak tanaman |
| Sumber | `S01`, `S02`, `S03` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 1. `early_blight` (Bercak kering)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Early blight |
| Penyebab | Jamur *Alternaria solani* atau *A. tomatophila* yang bertahan pada sisa tanaman sakit dan gulma |
| Keparahan | Sedang |
| Gejala | Bercak cokelat kehitaman berpola lingkaran konsentris seperti papan target dengan tepi menguning, umumnya berawal dari daun tua bagian bawah |
| Penanganan | Pangkas dan musnahkan daun bawah yang terinfeksi; tingkatkan sirkulasi udara antar tanaman; gunakan fungisida berbahan aktif mankozeb, klorotalonil, atau tembaga sesuai aturan |
| Pencegahan | Pasang mulsa untuk menahan percikan tanah; siram di area pangkal; terapkan rotasi tanaman, pembersihan sisa panen, dan pemupukan seimbang |
| Ke penyuluh bila | Bercak merambat ke daun pucuk, batang, atau buah ikut terserang |
| Sumber | `S01`, `S02`, `S04` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 2. `healthy` (Sehat)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Healthy |
| Penyebab | Tidak ada patogen atau hama terdeteksi |
| Keparahan | `tidak_ada` |
| Gejala | Daun berwarna hijau segar merata tanpa bercak, keriting abnormal, maupun perubahan warna mencolok |
| Penanganan | Tidak diperlukan tindakan pengendalian penyakit |
| Pencegahan | Lakukan pemantauan rutin terutama pada daun bawah; siram di pangkal; jaga jarak tanam; bersihkan gulma; periksa permukaan bawah daun terhadap hama |
| Ke penyuluh bila | Tanaman tampak layu atau pertumbuhannya terhambat meski daun terlihat sehat |
| Sumber | `S02`, `S04` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 3. `late_blight` (Hawar daun)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Late blight |
| Penyebab | Oomycete *Phytophthora infestans* yang menyebar sangat cepat saat cuaca sejuk dan lembap, serta dapat menyerang tanaman kentang |
| Keparahan | Tinggi |
| Gejala | Bercak basah tidak beraturan yang cepat menghitam atau kecokelatan; sering tampak lapisan putih mirip kapas di sisi bawah daun saat lembap; batang dan buah mudah membusuk |
| Penanganan | Segera cabut dan musnahkan bagian atau tanaman terinfeksi jauh dari lahan (jangan dijadikan kompos); aplikasikan fungisida protektan atau sistemik seperti mankozeb, klorotalonil, dimetomorf, atau simoksanil sesuai anjuran |
| Pencegahan | Hindari daun basah terlalu lama; beri jarak tanam lebih renggang; jauhkan dari lahan kentang bergejala; tanam varietas tahan bila tersedia |
| Ke penyuluh bila | Segera begitu terindikasi karena penyakit ini dapat merusak satu pertanaman dalam hitungan hari |
| Sumber | `S01`, `S03`, `S04` |
| Status | Ditinjau mandiri oleh pemilik proyek (`E4` `best.tflite` mencapai `AP50 = 0.9518` pada 65 instance uji `merged_test`) |

## 4. `leaf_mold` (Kapang daun)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Leaf mold |
| Penyebab | Jamur *Passalora fulva* (sinonim *Fulvia fulva*) yang berkembang pesat pada kelembapan di atas 85%, terutama di rumah kaca atau naungan |
| Keparahan | Sedang |
| Gejala | Bercak kuning pucat pada permukaan atas daun disertai lapisan beludru berwarna hijau zaitun hingga cokelat keunguan pada permukaan bawah |
| Penanganan | Turunkan kelembapan dengan memperbaiki ventilasi dan menghindari siraman dari atas daun; buang daun sakit; gunakan fungisida berbahan aktif klorotalonil atau tembaga bila perlu |
| Pencegahan | Pastikan sirkulasi udara lancar; atur jarak tanam; pangkas daun tua bagian bawah; pilih varietas yang tahan |
| Ke penyuluh bila | Infeksi menyebar cepat di dalam rumah lindung atau greenhouse |
| Sumber | `S01`, `S02` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 5. `mosaic_virus` (Virus mosaik)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Tomato mosaic virus (ToMV) / Tobacco mosaic virus (TMV) |
| Penyebab | Virus tanaman yang sangat mudah menular lewat kontak tangan, alat pangkas, sisa tanaman, dan benih |
| Keparahan | Sedang sampai tinggi |
| Gejala | Pola belang hijau muda dan hijau tua menyerupai mosaik; helai daun berkerut atau menyempit; pertumbuhan tanaman menjadi kerdil |
| Penanganan | Belum ada obat kimia untuk menyembuhkan tanaman terinfeksi virus; cabut dan musnahkan tanaman sakit serta cuci tangan dan sterilkan alat kerja setelah menyentuhnya |
| Pencegahan | Pilih benih bebas virus serta varietas tahan; jaga kebersihan alat kebun; hindari menyentuh produk tembakau sebelum merawat tanaman tomat |
| Ke penyuluh bila | Gejala muncul pada banyak tanaman atau sulit dibedakan dari serangan virus lain |
| Sumber | `S02`, `S03`, `S04` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 6. `septoria_spot` (Bercak septoria)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Septoria leaf spot |
| Penyebab | Jamur *Septoria lycopersici* yang terbawa percikan air tanah ke daun bagian bawah |
| Keparahan | Sedang |
| Gejala | Banyak bercak kecil membulat bertepi gelap dengan pusat abu abu atau cokelat muda dan kadang berbintik hitam kecil di tengah; daun bawah menguning lalu rontok |
| Penanganan | Buang daun bawah yang bergejala; aplikasikan fungisida berbahan aktif klorotalonil, mankozeb, atau tembaga sesuai anjuran |
| Pencegahan | Gunakan mulsa penutup tanah; siram di pangkal; pasang ajir agar daun tidak menyentuh tanah; rotasi tanaman dan bersihkan gulma famili Solanaceae |
| Ke penyuluh bila | Daun banyak rontok hingga buah terbuka terhadap paparan sinar matahari langsung |
| Sumber | `S01`, `S05` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 7. `spotted_spider_mites` (Tungau laba laba)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Two spotted spider mite (*Tetranychus urticae*) |
| Penyebab | Hama tungau mikroskopis (bukan jamur atau bakteri) yang berkembang pesat saat cuaca panas dan kering |
| Keparahan | Sedang sampai tinggi |
| Gejala | Bintik halus berwarna kuning atau keputihan pada daun yang membuat permukaan tampak kusam keperakan lalu mengering, disertai jaring halus di sisi bawah daun |
| Penanganan | Semprotkan air bertekanan lembut ke sisi bawah daun untuk menekan populasi; buang daun bergejala berat; gunakan akarisida seperti abamektin atau minyak hortikultura dengan rotasi bahan aktif |
| Pencegahan | Pantau bagian bawah daun saat musim kemarau; cegah tanaman mengalami cekaman kekeringan; lindungi musuh alami dan batasi pemakaian insektisida spektrum luas |
| Ke penyuluh bila | Populasi tungau tetap tinggi meski pengendalian sudah dilakukan |
| Sumber | `S02`, `S04` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 8. `target_spot` (Bercak target)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Target spot |
| Penyebab | Jamur *Corynespora cassiicola* yang tumbuh optimal di lingkungan hangat dan lembap |
| Keparahan | Sedang |
| Gejala | Bercak cokelat dengan lingkaran konsentris dan pusat yang tampak lebih terang menyerupai early blight; lesi juga dapat muncul di batang dan buah |
| Penanganan | Pangkas daun terinfeksi; perbaiki aliran udara antar baris tanaman; gunakan fungisida berbahan aktif klorotalonil atau mankozeb sesuai anjuran |
| Pencegahan | Atur jarak tanam dan pemangkasan daun bawah; siram di pangkal; lakukan rotasi lahan dan pembersihan sisa tanaman |
| Ke penyuluh bila | Sulit dibedakan dari early blight atau serangan meluas ke buah |
| Sumber | `S02`, `S04` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## 9. `yellow_leaf_curl` (Keriting daun kuning / TYLCV)

| Bagian | Penjelasan |
| :--- | :--- |
| Nama umum | Tomato yellow leaf curl virus (TYLCV, *Begomovirus*) |
| Penyebab | Virus yang ditularkan oleh serangga vektor kutu kebul (*Bemisia tabaci*), tidak menular lewat sentuhan langsung |
| Keparahan | Tinggi |
| Gejala | Tepi daun muda menguning, menggulung ke atas dan berkerut, ukuran daun mengecil, pertumbuhan tanaman kerdil, serta bunga mudah rontok |
| Penanganan | Belum ada obat kuratif; cabut dan musnahkan tanaman terinfeksi sejak dini serta kendalikan kutu kebul dengan perangkap likat kuning atau insektisida selektif sesuai anjuran |
| Pencegahan | Gunakan bibit tahan virus; semai di dalam rumah kasa pelindung serangga; pasang mulsa plastik perak; bersihkan gulma inang dan tanam tanaman penghalang di tepi kebun |
| Ke penyuluh bila | Banyak tanaman mulai menunjukkan gejala atau populasi kutu kebul meningkat tajam |
| Sumber | `S02`, `S06` |
| Status | Ditinjau mandiri oleh pemilik proyek |

## Ambang Risiko Cuaca (Memerlukan Validasi Agronomi)

> **Status:** Memerlukan tinjauan agronomi lanjutan pada tugas `T7.6`. Fitur cuaca hanya bersifat **Perkiraan** berdasarkan prakiraan 3 hari `OpenMeteo` sebagai pengingat kewaspadaan dini, bukan model epidemiologi pasti.

| Tingkat Risiko | Aturan Heuristik (Prakiraan 3 Hari) | Penyakit Terkait | Konstanta (`WeatherThresholds`) |
| :--- | :--- | :--- | :--- |
| **Tinggi** | Kelembapan relatif rata rata harian `RH > 85%` **dan** hari hujan (`>= 1.0 mm/hari`) minimal `2` hari berurutan | `late_blight`, `septoria_spot`, `early_blight` | `highHumidity = 85`, `highRainStreakDays = 2`, `rainDayMm = 1.0` |
| **Sedang** | Kelembapan relatif rata rata harian `RH > 75%` **atau** terdapat hari hujan (`>= 1.0 mm/hari`) | `leaf_mold`, `bacterial_spot` | `mediumHumidity = 75`, `rainDayMm = 1.0` |
| **Rendah** | Kondisi tidak memenuhi dua kategori di atas | Tidak ada | Tidak ada |

## Pertanyaan Terbuka & Status Keputusan

| Nomor | Pertanyaan | Status Keputusan |
| :--- | :--- | :--- |
| 1 | Pihak pemverifikasi konten penyakit (`PRD` nomor 8) | Terjawab: dirangkum mandiri oleh penulis dari sumber publik resmi tanpa pakar eksternal |
| 2 | Rujukan `S06` untuk virus keriting kuning | Terjawab: dipadukan antara pedoman PHT Balitsa/Kementan dan tautan UC IPM TYLCV |
| 3 | Penamaan Indonesia final tiap kelas | Terjawab: disamakan seluruhnya dengan peta label pada [Integrasi ML](ML-INTEGRATION.md) bagian 5 |
