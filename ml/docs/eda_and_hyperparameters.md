# EDA Dataset Gabungan & Hyperparameter Pelatihan (`E4_merged_n_640`)

Dokumen ini mencatat hasil Exploratory Data Analysis (EDA) dataset gabungan, strategi kurasi pencegahan kebocoran data, serta konfigurasi hyperparameter pelatihan dan export untuk model **YOLO26n `E4_merged_n_640`** ([Script Retrain Kaggle](../kaggle/retrain_yolo26_merged.py), [Ringkasan Retrain](../evaluation/retrain_summary.json), [Konfigurasi Argumen](../evaluation/args.yaml)).

## 1. EDA Dataset Gabungan (`E4_merged_n_640`)

Model sebelumnya (`E3_n_640`) hanya dilatih pada `701` gambar `train` dari `tomato-n9beu` v4 yang didominasi foto daun tunggal bergaya studio tanpa sampel negatif selain tomat, sehingga rentan menebak terlalu yakin ke kelas `late_blight` saat melihat daun sehat di luar distribusi. Pada `E4_merged_n_640`, dataset diperluas menjadi **17.936 gambar unik** dari 4 sumber Kaggle.

### 1.1 Sumber Dataset & Skema Pemetaan Kelas

| Sumber Kaggle | Peran | Penyesuaian Kelas & Label |
| :--- | :--- | :--- |
| `yusufmurtaza01/tomato-leaf-disease` | Dataset utama 10 kelas (termasuk subset lapangan `pd_*`) | Urutan kelas `0` sampai `9` identik dengan skema kanonik |
| `farukalam/tomato-leaf-diseases-detection-computer-vision` | Tambahan foto kamera lapangan (`IMG_*.jpg`) | Pemetaan ulang 6 kelas (`0` ke `0`, `1` ke `1`, `2` ke `2`, `3` ke `3`, `4` ke `4`, `5` ke `8`); kelas `6` (`black spot`) dilewati |
| `raihanshandiam/tomato-leaf-yolo-v4` | Baseline `v4` (`701` train, `200` valid, `100` test) | Urutan `0` sampai `9` identik; split `test` (`100`) dipisah sejak awal untuk perbandingan adil melawan `E3` |
| `yusufmurtaza01/plantdoc-object-detection-dataset` | Sampel negatif (bukan daun tomat) | Seluruh gambar berlabel kelas mengandung kata `tomato` dibuang; sisanya dijadikan label kosong (`[]`) agar model menekan deteksi palsu |

Urutan kelas kanonik tetap 10 kelas (`0` sampai `9`): `bacterial_spot`, `early_blight`, `healthy`, `late_blight`, `leaf_mold`, `mosaic_virus`, `septoria_spot`, `spotted_spider_mites`, `target_spot`, dan `yellow_leaf_curl`.

### 1.2 Komposisi Split, Foto Lapangan & Negatif Bukan Tomat

| Split | `yusuf_tomato` | `farukalam` | `v4` | `neg_plantdoc` | Total Gambar | Catatan |
| :--- | ---: | ---: | ---: | ---: | ---: | :--- |
| **`train` (unik)** | 12.152 | 584 | 701 | 800 | **14.237** | Deduplikasi MD5 ketat setelah `test` dan `val` |
| **`train` (efektif)** | 13.288 | 1.752 | 701 | 800 | **16.541** | Foto lapangan (`farukalam`, `pd_*`, kotak majemuk `>= 2`) diupsample **3x** (`train_effective` lapangan berjumlah `3.456` gambar) |
| **`val`** | 2.737 | 57 | 200 | 150 | **3.144** | Mencakup `176` foto lapangan dan `150` negatif bukan tomat |
| **`test`** | 304 | 31 | 100 | 120 | **555** | Terpisah total per MD5; mencakup `43` foto lapangan dan `120` negatif bukan tomat |
| **Total unik** | **15.193** | **672** | **1.001** | **1.070** | **17.936** | Naik **17.9x** dibanding dataset baseline `v4` (`1.001` gambar) |

### 1.3 Distribusi Instance Bounding Box per Kelas

Angka `train` mencakup efek upsampling 3x foto lapangan sesuai bagian `dataset_audit.class_instances` pada [Ringkasan Retrain](../evaluation/retrain_summary.json):

| ID | Kelas (`class_id`) | `train` | `val` | `test` |
| ---: | :--- | ---: | ---: | ---: |
| 0 | `bacterial_spot` | 2.446 | 417 | 54 |
| 1 | `early_blight` | 4.698 | 322 | 102 |
| 2 | `healthy` | 2.811 | 385 | 53 |
| 3 | `late_blight` | 3.009 | 424 | 65 |
| 4 | `leaf_mold` | 1.848 | 234 | 39 |
| 5 | `mosaic_virus` | 1.022 | 129 | 17 |
| 6 | `septoria_spot` | 2.539 | 409 | 59 |
| 7 | `spotted_spider_mites` | 1.419 | 322 | 44 |
| 8 | `target_spot` | 1.311 | 284 | 41 |
| 9 | `yellow_leaf_curl` | 2.435 | 404 | 51 |
| Total | **Seluruh instance** | **23.538** | **3.330** | **525** |

* **Rasio ketimpangan kelas (`train`):** `4.698 / 1.022 = 4.60x` (terbanyak `early_blight`, paling sedikit `mosaic_virus`; masih seimbang tanpa menghapus kelas mana pun).

### 1.4 Kurasi Data & Pencegahan Kebocoran Data

1. **Urutan pembentukan split ketat (`test`, lalu `val`, lalu `train`):** Hash MD5 setiap gambar dari `v4/test`, `farukalam/test`, dan potongan terstratifikasi sekitar 10% `yusuf_tomato/val` dikunci terlebih dahulu di `test`, kemudian `val`, lalu terakhir `train`. Gambar dengan MD5 yang sudah muncul di `test` atau `val` tidak pernah dimasukkan ke `train`.
2. **Validasi gambar & koordinat bounding box:** Gambar rusak atau berukuran di bawah `16 px` dibuang. Koordinat YOLO dinormalisasi dan dibatasi pada rentang `[0, 1]`, lalu kotak degenerasi (`width <= 0.002` atau `height <= 0.002`) dibuang.
3. **Upsampling foto lapangan 3x (`pd_*`, `farukalam`, kotak majemuk):** Gambar lapangan dan berdaun majemuk berjumlah jauh lebih sedikit daripada gambar daun tunggal studio, sehingga diberi bobot 3x melalui symlink agar fitur latar alami ikut dipelajari secara merata.

## 2. Hyperparameter Pelatihan, Augmentasi & Export

Dijalankan pada Kaggle GPU Tesla T4 (`ultralytics 8.4.227`, run `E4_merged_n_640`).

### 2.1 Hyperparameter Pelatihan Utama

| Parameter | Nilai | Alasan Pemakaian |
| :--- | :--- | :--- |
| `model` | `yolo26n.pt` | Kandidat mobile paling ringan (`~2.69 MB` w8a32), cepat di CPU ponsel (`imgsz=640`) |
| `imgsz` | `640` | Resolusi standar deteksi gejala bercak daun kecil dengan pemakaian memori terkendali |
| `epochs` | `60` | Dataset efektif sekitar 16.5k gambar (23x lebih banyak iterasi per epoch dibanding `E3`); cukup untuk konvergen |
| `patience` | `12` | Early stopping untuk mencegah overfitting tanpa memutus terlalu dini saat cosine LR |
| `batch` | `32` | Memaksimalkan utilisasi VRAM T4 sekaligus menstabilkan gradien batch |
| `amp` | `True` | Presisi campuran FP16 mempercepat pelatihan di GPU T4 tanpa mengorbankan akurasi |
| `cos_lr` | `True` | Penurunan learning rate halus menuju akhir pelatihan agar bobot lebih stabil untuk kuantisasi `w8a32` |
| `close_mosaic` | `10` | Mematikan mosaic di 10 epoch terakhir supaya model melihat citra penuh utuh sebelum berhenti |
| `cache` | `False` | Mencegah kehabisan RAM kontainer Kaggle pada dataset sekitar 18k gambar |
| `workers` / `seed` | `4` / `0` | Paralelisasi pembacaan disk yang seimbang serta reproduktibilitas split dan pelatihan |

### 2.2 Augmentasi Domain Lapangan

| Parameter | Nilai | Tujuan |
| :--- | :--- | :--- |
| `hsv_h` / `hsv_s` / `hsv_v` | `0.02` / `0.7` / `0.45` | Simulasi variasi pencahayaan matahari terik, teduh, dan warna daun kamera ponsel |
| `degrees` | `15.0` | Toleransi kemiringan pegangan kamera saat memotret di kebun |
| `translate` / `scale` | `0.12` / `0.55` | Variasi jarak kamera terhadap daun dari dekat sampai agak jauh |
| `fliplr` / `flipud` | `0.5` / `0.15` | Daun tidak selalu menghadap ke atas atau ke kiri saat difoto di tanaman |
| `mosaic` / `mixup` | `1.0` / `0.1` | Melatih detektor membaca konteks banyak daun dan latar campuran dalam satu frame |
| `erasing` | `0.3` | Ketahanan terhadap oklusi sebagian daun oleh jari, ranting, atau bayangan |

### 2.3 Konfigurasi Export & Ringkasan Evaluasi

* **Export:** `nms=False` (mempertahankan head YOLO26 `end2end` tanpa NMS dengan bentuk output `(1, 300, 6)`):
  * `best.pt`: `5.443.845` byte
  * `best.onnx` (`simplify=True`): `9.873.035` byte
  * `best_e2e_fp32.tflite`: `9.869.106` byte
  * **`best.tflite` (`quantize="w8a32"`):** `2.822.037` byte (`~2.69 MB`), divalidasi dengan `workers=0` dan `device="cpu"` agar bebas kebuntuan thread setelah inisialisasi LiteRT.
* **Ringkasan hasil evaluasi (`E4_merged_n_640`):**
  * `best.pt` (`merged_val`): `mAP50 = 0.9467`, `mAP50:95 = 0.8943`, `Precision = 0.9609`, `Recall = 0.8995` (puncak kurva F1 `0.93` pada `conf = 0.513`).
  * `best.pt` (`merged_test`): `mAP50 = 0.9580`, `mAP50:95 = 0.8694`.
  * **`best.tflite` (`tflite_e2e_w8a32`, `merged_test`):** `mAP50 = 0.9526`, `mAP50:95 = 0.7472`, `Precision = 0.9487`, `Recall = 0.8827` (selisih `mAP50` hanya **`0.0054` lebih rendah** dibanding `.pt`, lolos target paritas `<= 0.03`).
  * **Perbandingan langsung pada `v4_test` (`100` gambar):** `mAP50` meningkat dari `0.9666` (`E3`) menjadi **`0.9995`** (`E4`, dengan `healthy = 1.0` dan `late_blight = 1.0`).
  * **Subset murni lapangan (`field_test`):** `best.tflite` mencatat `mAP50 = 0.5904` (`healthy = 0.7930`, `late_blight = 0.8060`, `septoria_spot = 0.9505`, `early_blight = 0.7773`), menunjukkan foto kondisi kebun nyata jauh lebih menantang dibanding foto studio dan tetap terbantu oleh kontribusi foto koreksi pengguna untuk iterasi berikutnya.
  * **Uji gambar negatif (`120` daun bukan tomat PlantDoc):** Tingkat deteksi palsu hanya **`8.33%`** (`10` dari `120` gambar) pada `conf = 0.35` dan **`5.83%`** (`7` dari `120` gambar) pada `conf = 0.65`, tanpa kecenderungan salah tebak ke kelas `late_blight`.
