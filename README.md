# Daun-Computer-Vision — Deteksi Penyakit Daun Tomat (YOLO26n -> Flutter LiteRT)

Pipeline lengkap deteksi penyakit daun tomat berbasis **Ultralytics YOLO26** (pretrained COCO) dari audit dataset, perbandingan eksperimen, evaluasi split `test`, hingga export & validasi **LiteRT (`.tflite`)** siap integrasi ke **Flutter/Android** dan **ONNX**.

## Struktur Repository

```text
Daun-Computer-Vision/
├── README.md
├── notebooks/
│   └── tomato_yolo26_pipeline.ipynb       # Notebook Colab lengkap (end-to-end hijau)
├── docs/
│   ├── plan_yolo26_tomato.md              # Rencana eksekusi yang diikuti
│   ├── experiments.md                     # Tabel eksperimen & validasi export
│   └── experiments_log.json               # Log metrik validasi per eksperimen
├── models/
│   ├── data.yaml                          # Definisi 10 kelas dataset
│   ├── flutter/
│   │   ├── best.tflite                    # Model utama Flutter: YOLO26n w8a32 NMS-free (2.69 MB)
│   │   ├── labels.txt                     # Daftar label kelas (indeks 0..9)
│   │   └── variants/                      # Varian cadangan (FP32 e2e, raw w8a32, raw FP32)
│   ├── onnx/
│   │   ├── best.onnx                      # ONNX NMS-free (9.42 MB)
│   │   └── best_raw.onnx                  # ONNX raw one2many (9.40 MB)
│   └── pytorch/
│       └── best.pt                        # Checkpoint PyTorch terbaik (E3_n_640, 5.21 MB)
└── evaluation/
    ├── results.csv                        # Metrik per epoch E3_n_640
    ├── results.png                        # Kurva loss & mAP E3_n_640
    ├── confusion_matrix_normalized.png    # Confusion matrix ternormalisasi
    ├── F1_curve.png                       # Kurva F1-Confidence (puncak di 0.687)
    ├── PR_curve.png                       # Kurva Precision-Recall
    └── args.yaml                          # Konfigurasi training E3_n_640
```

## Ringkasan Eksperimen (Split `valid`)

| ID | Model | `imgsz` | Size `.pt` | `mAP50` (val) | `mAP50-95` (val) | GPU Inf | Kelas terlemah | Status |
|---|---|---:|---:|---:|---:|---:|---|---|
| E0 | `yolo26s` | 640 | 19.39 MB | 0.9966 | 0.8768 | 10.53 ms | `late_blight` (0.797) | Baseline |
| E1 | `yolo26s` | 800 | 19.42 MB | 0.9961 | **0.8940** | 16.03 ms | `leaf_mold` (0.821) | Resolusi naik |
| **E3** | **`yolo26n`** | **640** | **5.21 MB** | **0.9860** | **0.8765** | **4.61 ms** | `late_blight` (0.757) | **Pemenang mobile/Flutter** |
| E2 | `yolo26m` | 640 | - | - | - | - | - | Dilewati (terlalu berat untuk Flutter) |

---

# Tomato Leaf Disease Detection — YOLO26n (Mobile / Flutter Ready)

## 1. Ringkasan Model
- **Arsitektur & Checkpoint:** Ultralytics **YOLO26n** (`yolo26n.pt` pretrained COCO, run `E3_n_640`)
- **Ukuran Input (`imgsz`):** `640x640`
- **Jumlah Parameter:** ~2.39M (5.4 GFLOPs)
- **File Deployment Utama:**
  - Android / Flutter (ringan): `best.tflite` (`tflite_e2e_w8a32`, **2.69 MB**, LiteRT `w8a32` NMS-free)
  - Server / Umum: `best.onnx` (`onnx_e2e`, **9.42 MB**, NMS-free)
  - PyTorch Checkpoint: `best.pt` (**5.21 MB**)
- **Dataset:** Roboflow `tomato-leaf-diseases-0n4pp / tomato-n9beu`, version 4 (`701` train / `200` valid / `100` test)
- **Versi Ultralytics:** `8.4.226`

## 2. Daftar Kelas (Urutan Indeks 0–9)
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

## 3. Spesifikasi Input, Output & Preprocessing (Penting untuk Flutter)
- **Preprocessing:**
  - Resize dengan **letterbox** (menjaga aspect ratio, padding abu-abu) ke `640x640`.
  - Konversi warna ke **RGB**, layout **channels-first NCHW** `(1, 3, 640, 640)`, tipe `float32`.
  - Normalisasi skala `0.0` sampai `1.0` (`pixel / 255.0`), **tanpa** pengurangan mean/std.
- **Output `best.tflite` (YOLO26 NMS-free `end2end`):**
  - Shape output terverifikasi: **`(1, 300, 6)`** (`float32`).
  - Tiap baris berisi `[x1, y1, x2, y2, score, class_id]` dengan koordinat dalam skala piksel input `640x640`.
  - **Tidak perlu NMS** di aplikasi Flutter! Cukup filter baris dengan `score >= confidence_threshold`.
- **Threshold Confidence Terpilih:** **`0.687`** (puncak mean F1 = `0.9435` pada split `valid`; untuk pemakaian lapangan di kamera HP bisa di-tune ke `0.45–0.65` bila ingin recall lebih sensitif).

## 4. Ringkasan Metrik Evaluasi
- **Split `valid` (`best.pt`):**
  - `mAP50`: `0.9860` | `mAP50-95`: `0.8765` | `Precision`: `0.9473` | `Recall`: `0.9414`
  - Kelas terlemah (`valid`): `late_blight (0.757)`
- **Split `test`:**
  - `best.pt`: `mAP50 = 0.9411`, `mAP50-95 = 0.8297`
  - `best.onnx` (`onnx_e2e`): `mAP50 = 0.9799`, `mAP50-95 = 0.8544` (`10.2 ms` di T4)
  - `best.tflite` (`tflite_e2e_w8a32`, `2.69 MB`): `mAP50 = 0.9666`, `mAP50-95 = 0.8458` (`159.75 ms` di CPU Colab; varian FP32 `best_e2e_fp32.tflite` `98.38 ms`)
  - Kelas terlemah (`test` `.pt`): `late_blight (0.6181)` *(catatan: hanya terdapat 4 instance `late_blight` pada split `test`)*.

## 5. Cara Integrasi ke Flutter (Android)
1. Salin `best.tflite` (2.69 MB) dan `labels.txt` ke folder `assets/models/` di project Flutter Anda dan daftarkan di `pubspec.yaml`.
2. **Opsi Tercepat (Plugin Resmi `ultralytics_yolo`):**
   Gunakan package `ultralytics_yolo` dari pub.dev (`YOLOView` / `YOLO` API) yang sudah menangani metadata LiteRT, letterbox RGB NCHW `(1, 3, 640, 640)`, dan GPU/NNAPI delegate di Android.
3. **Opsi Interpreter Custom (`tflite_flutter`):**
   - Siapkan input `Float32List` berbentuk `[1, 3, 640, 640]` (planar RRR...GGG...BBB..., nilai `0.0..1.0`).
   - Baca output `[1, 300, 6]`, filter `score >= 0.687`, petakan `class_id` ke `labels.txt`, lalu un-letterbox koordinat `[x1, y1, x2, y2]` ke ukuran layar.
4. **Wajib sebelum rilis:** uji FPS/latency & suhu di HP Android target dengan foto kamera lapangan asli (pencahayaan beragam).

## 6. Info Paket `ultralytics`
```text
Name: ultralytics
Version: 8.4.226
Summary: Ultralytics YOLO 🚀 for SOTA object detection, instance segmentation, semantic segmentation, depth estimation, classification, pose estimation, oriented object detection, and multi-object tracking.
Home-page: https://ultralytics.com
Author: 
Author-email: Glenn Jocher <glenn.jocher@ultralytics.com>, Jing Qiu <jing.qiu@ultralytics.com>
License: AGPL-3.0
Location: /usr/local/lib/python3.13/dist-packages
Requires: matplotlib, numpy, nvidia-ml-py, opencv-python, pillow, polars, psutil, requests, torch, torchvision, ultralytics-platform, ultralytics-thop
Required-by:
```

