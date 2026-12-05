# DISEASE-KNOWLEDGE: tomasick

| Header | Isi |
|---|---|
| Tujuan | Konten info penyakit per kelas (sumber untuk `assets/data/diseases.json`) |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | `ML-INTEGRATION.md` §5 (label map), `DATA-MODEL.md` §4 (format JSON) |

> **Catatan:** Konten dirangkum dari rujukan publik dan direview sendiri oleh pemilik proyek (non-pakar, kebutuhan tugas Citra Digital). Hasil deteksi bersifat alat bantu, bukan diagnosis pasti. Saran kimia hanya menyebut nama bahan aktif umum, tanpa merek dan dosis; selalu ikuti label kemasan dan anjuran penyuluh.

## Sumber rujukan

| ID | Sumber | URL |
|---|---|---|
| S-01 | University of Minnesota Extension: halaman penyakit tomat (early blight, septoria, late blight, bacterial spot, leaf mold) | https://extension.umn.edu/ (cari judul penyakit) |
| S-02 | UC IPM: Tomato Pest Management Guidelines | https://ipm.ucanr.edu/agriculture/tomato/ |
| S-03 | Cornell Vegetable MD Online: Disease Factsheets | https://www.vegetables.cornell.edu/pest-management/disease-factsheets/ |
| S-04 | PlantVillage (Penn State): Tomato | https://plantvillage.psu.edu/topics/tomato/infos |
| S-05 | Wisconsin Horticulture: Septoria Leaf Spot | https://hort.extension.wisc.edu/articles/septoria-leaf-spot/ |
| S-06 | Balitsa / Kementan (pedoman PHT OPT tomat dan virus kuning keriting) dan UC IPM TYLCV | https://ipm.ucanr.edu/agriculture/tomato/ |

## Teks umum (tampil di semua entri penyakit)

- Hasil aplikasi adalah perkiraan, bukan diagnosis pasti.
- Untuk serangan luas atau ragu, hubungi penyuluh pertanian setempat (BPP).

---

## 0. `bacterial_spot` (Bercak bakteri)

| Bagian | Isi |
|---|---|
| Nama umum | Bacterial spot |
| Penyebab | Bakteri *Xanthomonas* spp. Menyebar lewat percikan air hujan, alat, tangan, dan benih terinfeksi |
| Keparahan | sedang sampai tinggi (cuaca hangat dan basah) |
| Gejala | Bercak kecil (< 3 mm) cokelat kehitaman, sering dengan lingkaran kuning; pusat bercak bisa berlubang; daun menguning dan rontok |
| Penanganan | Buang daun bergejala; jangan bekerja saat tanaman basah; bersihkan alat; semprotan berbahan aktif tembaga dapat membantu menekan penyebaran (konsultasikan ke penyuluh) |
| Pencegahan | Benih/bibit sehat; rotasi tanaman 2 sampai 3 musim dengan non-Solanaceae; siram di pangkal (bukan dari atas); jarak tanam cukup |
| Ke penyuluh bila | Bercak juga muncul di buah atau menyebar cepat ke banyak tanaman |
| Sumber | S-01, S-02, S-03 |
| Status | Direview pemilik proyek (non-pakar) |

## 1. `early_blight` (Bercak kering)

| Bagian | Isi |
|---|---|
| Nama umum | Early blight |
| Penyebab | Jamur *Alternaria solani* / *A. tomatophila*; bertahan di sisa tanaman dan gulma |
| Keparahan | sedang |
| Gejala | Bercak cokelat kehitaman dengan lingkaran konsentris (seperti papan target) dikelilingi kuning; mulai dari daun tua di bagian bawah |
| Penanganan | Pangkas dan musnahkan daun bawah yang terinfeksi; perbaiki sirkulasi udara; fungisida berbahan aktif seperti mankozeb, klorotalonil, atau tembaga sesuai anjuran |
| Pencegahan | Mulsa untuk mencegah percikan tanah; siram di pangkal; rotasi tanaman; bersihkan sisa tanaman setelah panen; pemupukan seimbang |
| Ke penyuluh bila | Bercak naik ke daun atas atau batang/buah ikut terserang |
| Sumber | S-01, S-02, S-04 |
| Status | Direview pemilik proyek (non-pakar) |

## 2. `healthy` (Sehat)

| Bagian | Isi |
|---|---|
| Nama umum | Healthy |
| Penyebab | Tidak ada |
| Keparahan | tidak_ada |
| Gejala | Daun hijau merata tanpa bercak, keriting, atau perubahan warna yang mencolok |
| Penanganan | Tidak perlu tindakan |
| Pencegahan | Pantau rutin terutama daun bawah; siram di pangkal; jaga jarak tanam; bersihkan gulma; periksa bagian bawah daun untuk hama |
| Ke penyuluh bila | Tanaman tampak layu atau tumbuh tidak normal walau daun terlihat sehat |
| Sumber | S-02, S-04 |
| Status | Direview pemilik proyek (non-pakar) |

## 3. `late_blight` (Hawar daun)

| Bagian | Isi |
|---|---|
| Nama umum | Late blight |
| Penyebab | Oomycete *Phytophthora infestans*; sangat cepat menyebar saat cuaca sejuk dan lembap (dataran tinggi, musim hujan); juga menyerang kentang |
| Keparahan | tinggi |
| Gejala | Bercak basah tidak beraturan, cepat menjadi cokelat kehitaman; lapisan putih seperti kapas di bawah daun saat lembap; batang dan buah bisa membusuk |
| Penanganan | Segera cabut dan musnahkan bagian/tanaman terinfeksi (jangan dijadikan kompos); fungisida protektan/sistemik (mis. mankozeb, klorotalonil, dimetomorf, simoksanil) sesuai anjuran |
| Pencegahan | Hindari daun basah lama; jarak tanam lebar; jauhkan dari pertanaman kentang terinfeksi; gunakan varietas tahan bila tersedia |
| Ke penyuluh bila | Segera begitu terdeteksi, karena dapat menghabisi satu lahan dalam hitungan hari |
| Sumber | S-01, S-03, S-04 |
| Status | Direview pemilik proyek (non-pakar). Kelas terlemah pada evaluasi (mAP50-95 test 0.618, hanya 4 instance uji) |

## 4. `leaf_mold` (Kapang daun)

| Bagian | Isi |
|---|---|
| Nama umum | Leaf mold |
| Penyebab | Jamur *Passalora fulva* (sin. *Fulvia fulva*); kelembapan sangat tinggi (> 85%), umum di greenhouse/rumah lindung |
| Keparahan | sedang |
| Gejala | Bercak kuning pucat di permukaan atas daun; di bawahnya lapisan beludru hijau zaitun hingga cokelat keunguan |
| Penanganan | Kurangi kelembapan (ventilasi, kurangi penyiraman dari atas); buang daun terinfeksi; fungisida (mis. klorotalonil, tembaga) sesuai anjuran |
| Pencegahan | Ventilasi baik; jarak tanam; pangkas daun bawah; varietas tahan |
| Ke penyuluh bila | Menyebar luas di rumah lindung |
| Sumber | S-01, S-02 |
| Status | Direview pemilik proyek (non-pakar) |

## 5. `mosaic_virus` (Virus mosaik)

| Bagian | Isi |
|---|---|
| Nama umum | Tomato mosaic virus (ToMV) / Tobacco mosaic virus (TMV) |
| Penyebab | Virus; menular sangat mudah lewat tangan, alat, sisa tanaman, dan benih |
| Keparahan | sedang sampai tinggi |
| Gejala | Pola belang hijau muda dan tua (mosaik) pada daun; daun berkerut atau menyempit; pertumbuhan terhambat |
| Penanganan | Tidak ada obat untuk tanaman terinfeksi. Cabut dan musnahkan tanaman bergejala; cuci tangan dan disinfeksi alat setelah menyentuhnya |
| Pencegahan | Benih/bibit sehat; varietas tahan; jangan merokok/memegang tembakau saat bekerja di tanaman; sanitasi alat |
| Ke penyuluh bila | Banyak tanaman bergejala atau ragu membedakan dengan virus lain |
| Sumber | S-02, S-03, S-04 |
| Status | Direview pemilik proyek (non-pakar) |

## 6. `septoria_spot` (Bercak septoria)

| Bagian | Isi |
|---|---|
| Nama umum | Septoria leaf spot |
| Penyebab | Jamur *Septoria lycopersici*; menyebar lewat percikan air dari tanah ke daun bawah |
| Keparahan | sedang |
| Gejala | Banyak bercak kecil bulat dengan tepi gelap dan pusat abu atau cokelat muda, kadang ada titik hitam kecil di tengah; mulai dari daun bawah, daun menguning lalu rontok |
| Penanganan | Buang daun bawah yang terinfeksi; fungisida (mis. klorotalonil, mankozeb, tembaga) sesuai anjuran |
| Pencegahan | Mulsa; siram di pangkal; rotasi tanaman; bersihkan gulma Solanaceae; ajir/turus agar daun tidak menyentuh tanah |
| Ke penyuluh bila | Daun rontok banyak sampai buah terpapar matahari langsung |
| Sumber | S-01, S-05 |
| Status | Direview pemilik proyek (non-pakar) |

## 7. `spotted_spider_mites` (Tungau laba-laba)

| Bagian | Isi |
|---|---|
| Nama umum | Two-spotted spider mite (*Tetranychus urticae*) |
| Penyebab | Hama tungau (bukan penyakit); berkembang cepat saat cuaca panas dan kering |
| Keparahan | sedang sampai tinggi |
| Gejala | Bintik-bintik kuning/putih halus pada daun; daun tampak kusam keperakan lalu mengering; jaring halus di bawah daun |
| Penanganan | Semprot air ke bawah daun untuk mengurangi populasi; buang daun parah; akarisida (mis. abamektin) atau sabun insektisida/minyak hortikultura sesuai anjuran; rotasi bahan aktif |
| Pencegahan | Pantau bawah daun saat kemarau; hindari tanaman kekurangan air; lestarikan musuh alami (tungau predator); kurangi insektisida spektrum luas |
| Ke penyuluh bila | Populasi tetap tinggi setelah pengendalian |
| Sumber | S-02, S-04 |
| Status | Direview pemilik proyek (non-pakar) |

## 8. `target_spot` (Bercak target)

| Bagian | Isi |
|---|---|
| Nama umum | Target spot |
| Penyebab | Jamur *Corynespora cassiicola*; cuaca hangat dan lembap |
| Keparahan | sedang |
| Gejala | Bercak cokelat dengan lingkaran konsentris dan pusat lebih terang, mirip early blight; bisa juga di batang dan buah |
| Penanganan | Buang daun terinfeksi; perbaiki sirkulasi udara; fungisida (mis. klorotalonil, mankozeb) sesuai anjuran |
| Pencegahan | Jarak tanam; pangkas daun bawah; siram di pangkal; rotasi; bersihkan sisa tanaman |
| Ke penyuluh bila | Sulit membedakan dengan early blight atau serangan meluas |
| Sumber | S-02, S-04 |
| Status | Direview pemilik proyek (non-pakar) |

## 9. `yellow_leaf_curl` (Keriting daun kuning / TYLCV)

| Bagian | Isi |
|---|---|
| Nama umum | Tomato yellow leaf curl virus (TYLCV, *Begomovirus*) |
| Penyebab | Virus yang ditularkan kutu kebul (*Bemisia tabaci*); tidak menular lewat sentuhan |
| Keparahan | tinggi |
| Gejala | Daun muda menguning di tepi, mengeriting dan menggulung ke atas, mengecil; tanaman kerdil; bunga rontok dan buah sedikit |
| Penanganan | Tidak ada obat. Cabut dan musnahkan tanaman bergejala sejak dini; kendalikan kutu kebul (perangkap kuning, insektisida selektif/nabati sesuai anjuran) |
| Pencegahan | Varietas tahan; persemaian dalam kasa anti-serangga; mulsa plastik perak; sanitasi gulma inang; tanaman penghalang (mis. jagung) di tepi lahan; rotasi dengan non-Solanaceae |
| Ke penyuluh bila | Banyak tanaman bergejala atau populasi kutu kebul tinggi |
| Sumber | S-02, S-06 |
| Status | Direview pemilik proyek (non-pakar) |

---

## Ambang risiko cuaca (perlu validasi agronomi)

> **Status: perlu validasi agronomi (dicek ulang di `T7.6`).** Fitur ini bersifat **Perkiraan** berbasis prakiraan 3 hari (Open-Meteo) untuk meningkatkan kewaspadaan, bukan model epidemiologi atau prediksi serangan pasti.

| Tingkat risiko | Aturan heuristik (prakiraan 3 hari) | Penyakit terkait | Konstanta (`WeatherThresholds`) |
|---|---|---|---|
| **Tinggi** | Rata-rata harian kelembapan relatif `RH > 85%` **dan** hujan (`>= 1.0 mm/hari`) minimal `2` hari berturut-turut | `late_blight`, `septoria_spot`, `early_blight` | `highHumidity = 85`, `highRainStreakDays = 2`, `rainDayMm = 1.0` |
| **Sedang** | Rata-rata harian `RH > 75%` **atau** ada hari hujan (`>= 1.0 mm/hari`) | `leaf_mold`, `bacterial_spot` | `mediumHumidity = 75`, `rainDayMm = 1.0` |
| **Rendah** | Tidak memenuhi kondisi di atas | — | — |

---

## Open Questions

| # | Pertanyaan | Status |
|---|---|---|
| 1 | Pakar yang memverifikasi (PRD OQ-8) | Terjawab: direview sendiri oleh pemilik proyek tanpa pakar eksternal (kebutuhan tugas Citra Digital) |
| 2 | URL resmi Balitsa/BSIP untuk S-06 | Terjawab: S-06 dipasangkan dengan rujukan pedoman PHT Balitsa/Kementan dan tautan UC IPM TYLCV |
| 3 | Nama Indonesia final per kelas (mis. "bercak kering" vs "hawar awal") | Terjawab: nama Indonesia dikunci sesuai `ML-INTEGRATION.md` §5 |
