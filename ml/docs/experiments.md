# Tabel Eksperimen YOLO26: Deteksi Penyakit Daun Tomat

| ID | Model | `imgsz` | Ukuran `.pt` (MB) | Dataset & Perubahan | `mAP50` (val) | `mAP50:95` (val) | Kelas Terlemah | Catatan |
| :--- | :--- | ---: | ---: | :--- | ---: | ---: | :--- | :--- |
| `E0` | `yolo26s` | 640 | 19.39 | `tomato-n9beu` v4 (701 train), baseline | 0.9966 | 0.8768 | `late_blight` (0.797) | `P=0.963`, `R=0.960` |
| `E1` | `yolo26s` | 800 | 19.42 | `tomato-n9beu` v4, resolusi naik | 0.9961 | 0.8940 | `leaf_mold` (0.821) | `P=0.957`, `R=0.970` |
| `E3` | `yolo26n` | 640 | 5.21 | `tomato-n9beu` v4, kandidat mobile awal | 0.9860 | 0.8765 | `late_blight` (0.757) | `P=0.947`, `R=0.941`; kurang general di foto lapangan luar domain |
| `E2` | `yolo26m` | 640 | N/A | Model lebih besar | N/A | N/A | N/A | Dilewati: terlalu berat untuk deployment Flutter dan Android |
| **`E4`** | **`yolo26n`** | **640** | **5.19** | **Dataset gabungan 4 sumber (17.936 gambar unik, upsampling lapangan 3x, 800 negatif bukan tomat, 60 epoch, `cos_lr=True`, augmentasi lapangan)** | **0.9467** | **0.8943** | `mosaic_virus` (0.7794 `mAP50:95`) | **Pemenang deployment (`E4_merged_n_640`):** `P=0.9609`, `R=0.8995`, negatif FPR @0.65 = `5.83%` |

**Pemenang aktif (target mobile dan Flutter):** `E4_merged_n_640` (`yolo26n`, `imgsz=640`, ukuran `5.19 MB` `.pt` dan `2.69 MB` `best.tflite`).
Detail EDA dan hyperparameter lengkap tercatat pada [EDA & Hyperparameter](eda_and_hyperparameters.md) dan [Ringkasan Retrain](../evaluation/retrain_summary.json).

## Validasi Hasil Export `E4_merged_n_640` (Split `test` Gabungan = 555 gambar)

| Format & Split Evaluasi | Ukuran (MB) | Output Shape | `mAP50` | `mAP50:95` | Precision | Recall | Selisih `mAP50` vs `.pt` | Status |
| :--- | ---: | :--- | ---: | ---: | ---: | ---: | :--- | :--- |
| `pt` (PyTorch), `merged_test` | 5.19 | `end2end` | 0.9580 | 0.8694 | 0.9392 | 0.9139 | `0.0000` (acuan) | Baseline (`E4`) |
| `tflite_e2e_fp32`, `merged_test` | 9.41 | `[(1, 300, 6)]` | 0.9540 | 0.7556 | 0.9708 | 0.8781 | `0.0040` lebih rendah | Lolos (`< 0.03` poin) |
| **`tflite_e2e_w8a32`, `merged_test`** | **2.69** | `[(1, 300, 6)]` | **0.9526** | **0.7472** | **0.9487** | **0.8827** | **`0.0054` lebih rendah** | **Aktif (`best.tflite`)** |
| `tflite_e2e_w8a32`, `v4_test` (100 img) | 2.69 | `[(1, 300, 6)]` | 0.9995 | 0.7896 | 0.9792 | 0.9580 | `0.0005` lebih rendah | Naik dibanding `E3` (`0.9666`) |
| `tflite_e2e_w8a32`, `field_test` (lapangan) | 2.69 | `[(1, 300, 6)]` | 0.5904 | 0.3393 | 0.5267 | 0.5518 | `0.0176` lebih rendah | Domain lapangan lebih menantang (`healthy` AP50 `0.793`, `late_blight` `0.806`) |

## Arsip Validasi `E3_n_640` (Baseline Sebelumnya pada Split `v4/test`)

| Format | Ukuran (MB) | Output Shape | `mAP50` Test | `mAP50:95` Test | Selisih vs `.pt` (poin) | Kecepatan (ms/img) | Status |
| :--- | ---: | :--- | ---: | ---: | :--- | ---: | :--- |
| `pt` (PyTorch) | 5.21 | `end2end` | 0.9411 | 0.8297 | `0.00` (acuan) | 5.48 | Baseline (`.pt`) |
| `onnx_e2e` | 9.42 | `[(1, 300, 6)]` | 0.9799 | 0.8544 | `2.47` lebih tinggi | 10.20 | Lolos |
| `tflite_e2e_fp32` | 9.41 | `[(1, 300, 6)]` | 0.9799 | 0.8544 | `2.47` lebih tinggi | 98.38 | Lolos |
| `tflite_e2e_w8a32` | 2.69 | `[(1, 300, 6)]` | 0.9666 | 0.8458 | `1.61` lebih tinggi | 159.75 | Digantikan oleh `E4` |
