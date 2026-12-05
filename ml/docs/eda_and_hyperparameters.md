# EDA Dataset Gabungan & Hyperparameter Training (`E4_merged_n_640`)

Dokumen ini mencatat hasil Exploratory Data Analysis (EDA) dataset gabungan, strategi kurasi anti-*leakage*, dan konfigurasi hyperparameter training + export untuk model **YOLO26n `E4_merged_n_640`** ([retrain_yolo26_merged.py](../kaggle/retrain_yolo26_merged.py), [retrain_summary.json](../evaluation/retrain_summary.json), [args.yaml](../evaluation/args.yaml)).

---

## 1. EDA Dataset Gabungan (`E4_merged_n_640`)

Model sebelumnya (`E3_n_640`) hanya dilatih pada `701` gambar `train` dari `tomato-n9beu` v4 (didominasi daun tunggal bergaya studio) tanpa sampel negatif non-tomat, sehingga rentan *overconfident* ke `late_blight` saat melihat daun sehat di luar distribusi. Pada `E4_merged_n_640`, dataset diperbesar menjadi **17.936 gambar unik** dari 4 sumber di Kaggle.

### 1.1 Sumber Dataset & Skema Mapping Kelas

| Sumber Kaggle | Peran | Penyesuaian Kelas & Label |
|---|---|---|
| `yusufmurtaza01/tomato-leaf-disease` | Dataset utama 10 kelas (termasuk subset lapangan `pd_*`) | Urutan kelas `0..9` identik dengan skema kanonik |
| `farukalam/tomato-leaf-diseases-detection-computer-vision` | Tambahan foto kamera lapangan (`IMG_*.jpg`) | Remap 6 kelas (`0->0`, `1->1`, `2->2`, `3->3`, `4->4`, `5->8`); kelas `6` (`black spot`) dilewati |
| `raihanshandiam/tomato-leaf-yolo-v4` | Baseline `v4` (`701` train / `200` valid / `100` test) | Urutan `0..9` identik; split `test` (`100`) dipisah sejak awal untuk perbandingan adil vs `E3` |
| `yusufmurtaza01/plantdoc-object-detection-dataset` | Sampel negatif (**bukan** daun tomat) | Seluruh gambar berlabel kelas mengandung kata `tomato` dibuang; sisanya dijadikan label kosong (`[]`) agar model menekan *false positive* |

Urutan kelas kanonik tetap 10 kelas (`0..9`): `bacterial_spot`, `early_blight`, `healthy`, `late_blight`, `leaf_mold`, `mosaic_virus`, `septoria_spot`, `spotted_spider_mites`, `target_spot`, `yellow_leaf_curl`.

### 1.2 Komposisi Split, Foto Lapangan & Negatif Non-Tomat

| Split | `yusuf_tomato` | `farukalam` | `v4` | `neg_plantdoc` | Total Gambar | Catatan |
|---|---:|---:|---:|---:|---:|---|
| **`train` (unik)** | 12.152 | 584 | 701 | 800 | **14.237** | Deduplikasi MD5 ketat setelah `test` dan `val` |
| **`train` (efektif)** | 13.288 | 1.752 | 701 | 800 | **16.541** | Foto lapangan (`farukalam`, `pd_*`, multi-box `>= 2`) di-*upsample* **3x** (`train_effective` lapangan = `3.456` gambar) |
| **`val`** | 2.737 | 57 | 200 | 150 | **3.144** | Mencakup `176` foto lapangan + `150` negatif non-tomat |
| **`test`** | 304 | 31 | 100 | 120 | **555** | Terpisah total per MD5; mencakup `43` foto lapangan + `120` negatif non-tomat |
| **Total unik** | **15.193** | **672** | **1.001** | **1.070** | **17.936** | Naik **17,9x** dari dataset baseline `v4` (`1.001`) |

### 1.3 Distribusi Instance Bounding Box per Kelas

Angka `train` mencakup efek *upsampling* 3x foto lapangan sesuai `dataset_audit.class_instances` pada [retrain_summary.json](../evaluation/retrain_summary.json):

| ID | Kelas (`class_id`) | `train` | `val` | `test` |
|---:|---|---:|---:|---:|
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
| — | **Total instance** | **23.538** | **3.330** | **525** |

- **Rasio ketimpangan kelas (`train`):** `4.698 / 1.022 = 4,60x` (terbanyak `early_blight`, paling sedikit `mosaic_virus`; masih wajar tanpa mendrop kelas mana pun).

### 1.4 Kurasi Data & Pencegahan Kebocoran (*Data Leakage*)

1. **Urutan pembentukan split ketat (`test` -> `val` -> `train`):** Hash MD5 setiap gambar dari `v4/test`, `farukalam/test`, dan potongan terstratifikasi ~10% `yusuf_tomato/val` dikunci terlebih dahulu di `test`, lalu `val`, terakhir `train`. Gambar dengan MD5 yang sudah muncul di `test` atau `val` tidak pernah masuk ke `train`.
2. **Validasi gambar & koordinat bounding box:** Gambar rusak atau berukuran `< 16 px` dibuang. Koordinat YOLO dinormalisasi dan di-*clamp* ke `[0, 1]`, lalu kotak degen (`width <= 0.002` atau `height <= 0.002`) dibuang.
3. **Upsampling foto lapangan 3x (`pd_*`, `farukalam`, multi-box):** Gambar lapangan dan berdaun majemuk jauh lebih sedikit daripada gambar daun tunggal studio, sehingga diberi bobot 3x via symlink agar fitur latar alami ikut dipelajari merata.

---

## 2. Hyperparameter Training, Augmentasi & Export

Dijalankan pada Kaggle GPU Tesla T4 (`ultralytics 8.4.227`, run `E4_merged_n_640`).

### 2.1 Hyperparameter Training Utama

| Parameter | Nilai | Alasan Pemakaian |
|---|---|---|
| `model` | `yolo26n.pt` | Kandidat mobile paling ringan (`~2.69 MB` w8a32), cepat di CPU ponsel (`imgsz=640`) |
| `imgsz` | `640` | Resolusi standar deteksi gejala bercak daun kecil dengan memori terkendali |
| `epochs` | `60` | Dataset efektif ~16,5k gambar (23x lebih banyak iterasi per epoch vs E3); cukup untuk konvergen |
| `patience` | `12` | Early stopping agar mencegah overfitting tanpa memutus terlalu dini saat cosine LR |
| `batch` | `32` | Memaksimalkan utilisasi VRAM T4 dengan stabilisasi gradien batch lebih besar |
| `amp` | `True` | Mixed-precision FP16 mempercepat training di GPU T4 tanpa mengorbankan akurasi |
| `cos_lr` | `True` | Penurunan learning rate halus menuju akhir training agar bobot lebih stabil untuk kuantisasi `w8a32` |
| `close_mosaic` | `10` | Mematikan mosaic di 10 epoch terakhir supaya model melihat citra penuh utuh sebelum berhenti |
| `cache` | `False` | Mencegah OOM RAM container Kaggle pada dataset ~18k gambar |
| `workers` / `seed` | `4` / `0` | Paralelisasi disk loader seimbang + reproduktibilitas split dan training |

### 2.2 Augmentasi Domain Lapangan

| Parameter | Nilai | Tujuan |
|---|---|---|
| `hsv_h` / `hsv_s` / `hsv_v` | `0.02` / `0.7` / `0.45` | Simulasi variasi pencahayaan matahari terik, teduh, dan warna daun kamera HP |
| `degrees` | `15.0` | Toleransi kemiringan pegangan kamera di kebun |
| `translate` / `scale` | `0.12` / `0.55` | Variasi jarak kamera terhadap daun (dekat sampai agak jauh) |
| `fliplr` / `flipud` | `0.5` / `0.15` | Daun tidak selalu menghadap ke atas/kiri saat dipotret di tanaman |
| `mosaic` / `mixup` | `1.0` / `0.1` | Memaksa detektor melihat konteks banyak daun & latar campuran dalam satu frame |
| `erasing` | `0.3` | Ketahanan terhadap oklusi sebagian daun oleh jari, ranting, atau bayangan |

### 2.3 Konfigurasi Export & Ringkasan Evaluasi

- **Export:** `nms=False` (mempertahankan head YOLO26 `end2end` NMS-free dengan output `(1, 300, 6)`):
  - `best.pt`: `5.443.845` byte
  - `best.onnx` (`simplify=True`): `9.873.035` byte
  - `best_e2e_fp32.tflite`: `9.869.106` byte
  - **`best.tflite` (`quantize="w8a32"`)**: `2.822.037` byte (~2,69 MB) — validasi LiteRT dijalankan dengan `workers=0` dan `device="cpu"` agar bebas *fork deadlock* setelah inisialisasi LiteRT/JAX.
- **Ringkasan hasil evaluasi (`E4_merged_n_640`):**
  - `best.pt` (`merged_val`): `mAP50 = 0.9467`, `mAP50-95 = 0.8943`, `Precision = 0.9609`, `Recall = 0.8995` (puncak kurva F1 `0.93` pada `conf = 0.513`).
  - `best.pt` (`merged_test`): `mAP50 = 0.9580`, `mAP50-95 = 0.8694`.
  - **`best.tflite` (`tflite_e2e_w8a32`, `merged_test`)**: `mAP50 = 0.9526`, `mAP50-95 = 0.7472`, `Precision = 0.9487`, `Recall = 0.8827` (selisih `mAP50` hanya **`-0.0054`** vs `.pt`, lolos target paritas `<= 0.03`).
  - **Perbandingan langsung pada `v4_test` (`100` gambar):** `mAP50` meningkat dari `0.9666` (`E3`) menjadi **`0.9995`** (`E4`, dengan `healthy = 1.0` dan `late_blight = 1.0`).
  - **Subset murni lapangan (`field_test`):** `best.tflite` mencatat `mAP50 = 0.5904` (`healthy = 0.7930`, `late_blight = 0.8060`, `septoria_spot = 0.9505`, `early_blight = 0.7773`), menunjukkan foto lapangan *in-the-wild* masih jauh lebih menantang daripada foto studio dan tetap membutuhkan kontribusi foto pengguna (fitur feedback M5) untuk peningkatan lanjutan.
  - **Uji gambar negatif (`120` daun non-tomat PlantDoc):** *false positive rate* hanya **`8,33%`** (10/120 gambar) pada `conf = 0.35` dan **`5,83%`** (7/120 gambar) pada `conf = 0.65`, tanpa kecenderungan salah tebak ke `late_blight`.
