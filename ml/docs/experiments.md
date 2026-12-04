# Tabel Eksperimen YOLO26 — Deteksi Penyakit Daun Tomat

| ID | Model | imgsz | Size .pt (MB) | Perubahan | mAP50 (val) | mAP50-95 (val) | GPU Inf (ms) | Kelas terlemah | Catatan |
|---|---|---|---|---|---|---|---|---|---|
| E0 | yolo26s | 640 | 19.39 | baseline | 0.9966 | 0.8768 | 10.53 | late_blight (0.797) | P=0.963, R=0.960 |
| E1 | yolo26s | 800 | 19.42 | resolusi naik | 0.9961 | 0.8940 | 16.03 | leaf_mold (0.821) | P=0.957, R=0.970 |
| E3 | yolo26n | 640 | 5.21 | kandidat mobile | 0.9860 | 0.8765 | 4.61 | late_blight (0.757) | P=0.947, R=0.941 |
| E2 | yolo26m | 640 | - | model lebih besar | - | - | - | - | Dilewati: terlalu berat untuk deploy Flutter/Android |

**Pemenang terpilih (target mobile/Flutter):** `E3_n_640` (`yolo26n`, `imgsz=640`, `size=5.21 MB`).
Pada resolusi mobile `640`, `yolo26n` hanya berselisih `-0.03` poin mAP50-95 dari `yolo26s` dengan ukuran ~3.7x lebih kecil dan ~2.3x lebih cepat.

## Validasi Hasil Export (`E3_n_640` pada Split `test`)

| Format | Size (MB) | Output Shape | TEST mAP50 | TEST mAP50-95 | Delta vs .pt (poin) | Delta vs FP32 (poin) | Inf (ms/img) | Status |
|---|---|---|---|---|---|---|---|---|
| pt (PyTorch) | 5.21 | `end2end` | 0.9411 | 0.8297 | +0.00 | +0.00 | 5.48 | BASELINE (.pt) |
| onnx | 9.4 | `[(1, 14, 8400)]` | 0.9800 | 0.8593 | +2.95 | +0.00 | 7.21 | LOLOS (<1 poin drop) |
| onnx_e2e | 9.42 | `[(1, 300, 6)]` | 0.9799 | 0.8544 | +2.47 | +0.00 | 10.2 | LOLOS (<1 poin drop) |
| tflite_fp32 | 9.44 | `[(1, 14, 8400)]` | 0.9800 | 0.8593 | +2.95 | +0.00 | 116.26 | LOLOS (<1 poin drop) |
| tflite_w8a32 | 2.72 | `[(1, 14, 8400)]` | 0.9768 | 0.8515 | +2.18 | -0.78 | 159.92 | LOLOS (<1 poin drop) |
| tflite_int8 | 2.85 | `[(1, 14, 8400)]` | 0.9662 | 0.8421 | +1.24 | -1.72 | 141.12 | DROP (>=1 poin vs FP32) |
| tflite_e2e_fp32 | 9.41 | `[(1, 300, 6)]` | 0.9799 | 0.8544 | +2.47 | +0.00 | 98.38 | LOLOS (<1 poin drop) |
| tflite_e2e_w8a32 | 2.69 | `[(1, 300, 6)]` | 0.9666 | 0.8458 | +1.61 | -0.86 | 159.75 | LOLOS (<1 poin drop) |
