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
│   │   └── experiments_log.json               # Log metrik validasi per eksperimen
│   ├── models/
│   │   ├── data.yaml                          # Definisi 10 kelas dataset
│   │   ├── flutter/
│   │   │   ├── best.tflite                    # Model utama Flutter: YOLO26n w8a32 NMS-free (2.69 MB)
│   │   │   ├── labels.txt                     # Daftar label kelas (indeks 0..9)
│   │   │   └── variants/                      # Varian cadangan (FP32 e2e, raw w8a32, raw FP32)
│   │   ├── onnx/
│   │   │   ├── best.onnx                      # ONNX NMS-free (9.42 MB)
│   │   │   └── best_raw.onnx                  # ONNX raw one2many (9.40 MB)
│   │   └── pytorch/
│   │       └── best.pt                        # Checkpoint PyTorch terbaik (E3_n_640, 5.21 MB)
│   └── evaluation/
│       ├── results.csv                        # Metrik per epoch E3_n_640
│       ├── results.png                        # Kurva loss & mAP E3_n_640
│       ├── confusion_matrix_normalized.png    # Confusion matrix ternormalisasi
│       ├── F1_curve.png                       # Kurva F1-Confidence (puncak di 0.687)
│       ├── PR_curve.png                       # Kurva Precision-Recall
│       └── args.yaml                          # Konfigurasi training E3_n_640
└── tomasick/
    ├── docs/                                  # PRD, USER-FLOWS, ARCHITECTURE, ML-INTEGRATION,
    │                                          # DATA-MODEL, DISEASE-KNOWLEDGE, TECH-DECISIONS,
    │                                          # TESTING, ROADMAP, DESIGN
    └── .agents/skills/humanizer/              # Panduan gaya bahasa alami untuk copy UI
```

## Ringkasan Model Terpilih (`ml/`)

- **Arsitektur & Run:** Ultralytics **YOLO26n** (`yolo26n.pt` pretrained COCO, run `E3_n_640`, `imgsz=640`, ~2.39M parameter, 5.4 GFLOPs)
- **Dataset:** Roboflow `tomato-leaf-diseases-0n4pp / tomato-n9beu`, version 4 (`701` train / `200` valid / `100` test)
- **Versi Ultralytics:** `8.4.226`
- **File Deployment Utama:**
  - Android / Flutter: `ml/models/flutter/best.tflite` (`tflite_e2e_w8a32`, **2.69 MB**, LiteRT `w8a32` NMS-free)
  - Server / Umum: `ml/models/onnx/best.onnx` (`onnx_e2e`, **9.42 MB**, NMS-free)
  - PyTorch Checkpoint: `ml/models/pytorch/best.pt` (**5.21 MB**)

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
- **Threshold F1 puncak (`valid`):** `0.687` (mean F1 `0.9435`).

### Ringkasan Eksperimen (Split `valid`)

| ID | Model | `imgsz` | Size `.pt` | `mAP50` (val) | `mAP50-95` (val) | GPU Inf | Kelas terlemah | Status |
|---|---|---:|---:|---:|---:|---:|---|---|
| E0 | `yolo26s` | 640 | 19.39 MB | 0.9966 | 0.8768 | 10.53 ms | `late_blight` (0.797) | Baseline |
| E1 | `yolo26s` | 800 | 19.42 MB | 0.9961 | **0.8940** | 16.03 ms | `leaf_mold` (0.821) | Resolusi naik |
| **E3** | **`yolo26n`** | **640** | **5.21 MB** | **0.9860** | **0.8765** | **4.61 ms** | `late_blight` (0.757) | **Pemenang mobile/Flutter** |
| E2 | `yolo26m` | 640 | - | - | - | - | - | Dilewati (terlalu berat untuk Flutter) |

### Evaluasi Split `test` (`E3_n_640`)

- **Split `valid` (`best.pt`):** `mAP50 = 0.9860`, `mAP50-95 = 0.8765`, `Precision = 0.9473`, `Recall = 0.9414` (kelas terlemah: `late_blight = 0.757`).
- **Split `test`:**
  - `best.pt`: `mAP50 = 0.9411`, `mAP50-95 = 0.8297` (kelas terlemah: `late_blight = 0.6181`, hanya 4 instance di split `test`).
  - `best.onnx` (`onnx_e2e`, `9.42 MB`): `mAP50 = 0.9799`, `mAP50-95 = 0.8544` (`10.2 ms` di T4).
  - `best.tflite` (`tflite_e2e_w8a32`, `2.69 MB`): `mAP50 = 0.9666`, `mAP50-95 = 0.8458` (`159.75 ms` di CPU Colab; varian FP32 `best_e2e_fp32.tflite` `98.38 ms`).

## Aplikasi Flutter (`tomasick/`)

Aplikasi Android native berbasis Flutter yang menjalankan `ml/models/flutter/best.tflite` secara **on-device dan 100% offline** (live camera + bounding box, capture/galeri, panduan penanganan penyakit, penanganan ketidakpastian, riwayat lokal, dan feedback koreksi hasil).

- **Stack:** Flutter, `ultralytics_yolo`, Riverpod, `go_router`, `drift` (SQLite), APK universal (`minSdk 24`, ≤ 80 MB).
- **Build APK:** dijalankan lewat GitHub Actions (`.github/workflows/build-apk.yml`).
