# Daun-Computer-Vision — Deteksi Penyakit Daun Tomat (YOLO26n + tomasick)

Monorepo tugas Citra Digital untuk deteksi penyakit daun tomat secara on-device dan 100% offline:
- **`ml/`**: pipeline pelatihan, evaluasi, dan export model **Ultralytics YOLO26** ke **LiteRT (`.tflite`)** dan **ONNX**.
- **`tomasick/`**: dokumentasi desain, arsitektur, dan rencana implementasi aplikasi Android Flutter offline **tomasick**.

## Struktur Repository

```text
Daun-Computer-Vision/
├── README.md
├── .gitignore
├── ml/
│   ├── notebooks/
│   │   └── tomato_yolo26_pipeline.ipynb       # Notebook pipeline end-to-end (Kaggle / Colab / lokal)
│   ├── docs/
│   │   ├── plan_yolo26_tomato.md              # Rencana eksekusi pipeline ML
│   │   ├── experiments.md                     # Tabel eksperimen & validasi export
│   │   ├── experiments_log.json               # Log metrik validasi per eksperimen
│   │   └── eda_and_hyperparameters.md         # EDA dataset gabungan 4 sumber & hyperparameter E4
│   ├── kaggle/
│   │   ├── kernel-metadata.json               # Konfigurasi Kaggle CLI GPU kernel
│   │   └── retrain_yolo26_merged.py           # Script retrain gabungan 4 sumber + export LiteRT
│   ├── models/
│   │   ├── data.yaml                          # Definisi 10 kelas dataset
│   │   ├── flutter/
│   │   │   ├── best.tflite                    # Model utama Flutter: YOLO26n E4 w8a32 NMS-free (2.69 MB)
│   │   │   ├── labels.txt                     # Daftar label kelas (indeks 0..9)
│   │   │   └── variants/                      # Varian cadangan (FP32 e2e, raw w8a32, raw FP32)
│   │   ├── onnx/
│   │   │   ├── best.onnx                      # ONNX NMS-free E4 (9.42 MB)
│   │   │   └── best_raw.onnx                  # ONNX raw one2many E3 (9.40 MB)
│   │   └── pytorch/
│   │       └── best.pt                        # Checkpoint PyTorch terbaik (E4_merged_n_640, 5.19 MB)
│   └── evaluation/
│       ├── results.csv                        # Metrik per epoch E4_merged_n_640
│       ├── results.png                        # Kurva loss & mAP E4_merged_n_640
│       ├── confusion_matrix_normalized.png    # Confusion matrix ternormalisasi E4_merged_n_640
│       ├── F1_curve.png                       # Kurva F1-Confidence (puncak 0.93 di 0.513)
│       ├── PR_curve.png                       # Kurva Precision-Recall E4_merged_n_640
│       ├── retrain_summary.json               # Ringkasan audit dataset, metrik split, & uji negatif
│       └── args.yaml                          # Konfigurasi training & export E4_merged_n_640
└── tomasick/
    ├── docs/                                  # PRD, USER-FLOWS, ARCHITECTURE, ML-INTEGRATION,
    │                                          # DATA-MODEL, DISEASE-KNOWLEDGE, TECH-DECISIONS,
    │                                          # TESTING, ROADMAP, DESIGN
    └── .agents/skills/humanizer/              # Panduan gaya bahasa alami untuk copy UI
```

## Ringkasan Model Terpilih (`ml/`)

- **Arsitektur & Run:** Ultralytics **YOLO26n** (`yolo26n.pt` pretrained COCO, run **`E4_merged_n_640`**, `imgsz=640`)
- **Dataset Gabungan (Kaggle CLI):** **17.936 gambar unik** dari 4 sumber (`yusufmurtaza01/tomato-leaf-disease`, `farukalam/tomato-leaf-diseases-detection-computer-vision`, `raihanshandiam/tomato-leaf-yolo-v4`, serta subset negatif non-tomat `yusufmurtaza01/plantdoc-object-detection-dataset`):
  - `train`: `14.237` unik (`16.541` efektif dengan *upsampling* 3x foto lapangan + `800` negatif non-tomat)
  - `val`: `3.144` gambar (termasuk `150` negatif non-tomat)
  - `test`: `555` gambar (dipisah duluan berdasarkan MD5; mencakup `100` `v4/test`, `31` `farukalam/test`, `304` `yusuf_tomato` terstratifikasi, dan `120` negatif non-tomat)
- **Versi Ultralytics:** `8.4.227`
- **Dokumentasi EDA & Hyperparameter:** [ml/docs/eda_and_hyperparameters.md](ml/docs/eda_and_hyperparameters.md)
- **File Deployment Utama:**
  - Android / Flutter: `ml/models/flutter/best.tflite` (`tflite_e2e_w8a32`, **2.69 MB** / `2.822.037` byte, LiteRT `w8a32` NMS-free)
  - Server / Umum: `ml/models/onnx/best.onnx` (`onnx_e2e`, **9.42 MB**, NMS-free)
  - PyTorch Checkpoint: `ml/models/pytorch/best.pt` (**5.19 MB**)

### Daftar Kelas (Indeks 0–9)

- `0`: `bacterial_spot`
- `1`: `early_blight`
- `2`: `healthy`
- `3`: `late_blight`
- `4`: `leaf_mold`
- `5`: `mosaic_virus`
- `6`: `septoria_spot`
- `7`: `spotted_spider_mites`
- `8`: `target_spot`
- `9`: `yellow_leaf_curl`

### Spesifikasi Input & Output (`best.tflite`)

- **Input:** RGB 640×640, layout NCHW `(1, 3, 640, 640)` `float32`, normalisasi `0.0..1.0` (`pixel / 255.0`), resize letterbox tanpa pengurangan mean/std.
- **Output (`end2end` NMS-free):** `(1, 300, 6)` `float32`, tiap baris `[x1, y1, x2, y2, score, class_id]`. Tidak memerlukan langkah NMS tambahan.
- **Threshold F1 puncak (`valid` `E4`):** `0.513` (all classes F1 `0.93`).

### Ringkasan Eksperimen & Evaluasi (`E4_merged_n_640`)

| ID | Model | `imgsz` | Size `.pt` | `mAP50` (val) | `mAP50-95` (val) | GPU Inf | Kelas terlemah | Status |
|---|---|---:|---:|---:|---:|---:|---|---|
| E0 | `yolo26s` | 640 | 19.39 MB | 0.9966 | 0.8768 | 10.53 ms | `late_blight` (0.797) | Baseline `v4` |
| E1 | `yolo26s` | 800 | 19.42 MB | 0.9961 | 0.8940 | 16.03 ms | `leaf_mold` (0.821) | Resolusi naik `v4` |
| E3 | `yolo26n` | 640 | 5.21 MB | 0.9860 | 0.8765 | 4.61 ms | `late_blight` (0.757) | Mobile `v4` (digantikan `E4`) |
| E2 | `yolo26m` | 640 | - | - | - | - | - | Dilewati (terlalu berat untuk Flutter) |
| **E4** | **`yolo26n`** | **640** | **5.19 MB** | **0.9467** | **0.8943** | — | `mosaic_virus` (0.779) | **Pemenang aktif (dataset gabungan 17.936 gambar)** |

### Evaluasi Split `test` & Paritas (`E4_merged_n_640`)

- **Split `val` (`best.pt`):** `mAP50 = 0.9467`, `mAP50-95 = 0.8943`, `Precision = 0.9609`, `Recall = 0.8995`.
- **Split `test` gabungan (`555` gambar):**
  - `best.pt`: `mAP50 = 0.9580`, `mAP50-95 = 0.8694`.
  - `best_e2e_fp32.tflite` (`9.41 MB`): `mAP50 = 0.9540`, `mAP50-95 = 0.7556`.
  - `best.tflite` (`tflite_e2e_w8a32`, `2.69 MB`): **`mAP50 = 0.9526`**, `mAP50-95 = 0.7472`, `Precision = 0.9487`, `Recall = 0.8827` (selisih `-0.0054` vs `.pt`; `healthy = 0.9694`, `late_blight = 0.9518`).
- **Uji `v4/test` (`100` gambar):** `best.tflite` `mAP50 = 0.9995` (naik dari `0.9666` pada `E3`).
- **Uji subset murni lapangan (`field_test`):** `best.tflite` `mAP50 = 0.5904` (`healthy = 0.7930`, `late_blight = 0.8060`).
- **Uji negatif non-tomat (`120` gambar PlantDoc):** *false positive rate* `8,33%` (@ `conf=0.35`) dan `5,83%` (@ `conf=0.65`), tanpa kecenderungan salah tebak ke `late_blight`.

## Aplikasi Flutter (`tomasick/`)

Aplikasi Android native berbasis Flutter yang menjalankan `ml/models/flutter/best.tflite` secara **on-device dan 100% offline** (live camera + bounding box, capture/galeri, panduan penanganan penyakit, penanganan ketidakpastian, riwayat lokal, dan feedback koreksi hasil).

- **Stack:** Flutter, `ultralytics_yolo`, Riverpod, `go_router`, `drift` (SQLite), APK universal (`minSdk 24`, ≤ 80 MB).
- **Build APK:** dijalankan lewat GitHub Actions (`.github/workflows/build-apk.yml`).
