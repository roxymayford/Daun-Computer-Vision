# Asumsi dan Keputusan Terkunci (`ml/kd/`)

Dokumen ini mencatat seluruh keputusan desain, kompromi komputasi, dan asumsi eksperimen untuk penelitian Knowledge Distillation dari **YOLO26s** ke detektor student berbackbone ringan (**GhostNet-1.0, MobileNetV3-Large, ResNet-18, ResNet-50**).

1. **Teacher utama = YOLO26s (bukan YOLO26m):**
   - Sesuai keputusan replan dan keterbatasan GPU Kaggle T4, teacher utama adalah **YOLO26s** (`ml/kd/weights/teacher_yolo26s.pt`) yang dilatih dengan split serta hyperparameter `E4_merged_n_640` (`ml/evaluation/args.yaml`: `epochs=60`, `patience=12`, `imgsz=640`, `cos_lr=True`, `close_mosaic=10`, augmentasi lapangan). `batch=16` dipakai agar aman dari OOM VRAM T4 pada varian `s`.
   - Pembanding on-device adalah **YOLO26n** hasil training yang sudah ada di `ml/models/pytorch/best.pt`.

2. **Split dataset beku (`ml/kd/splits/`):**
   - Skrip baseline `ml/kaggle/retrain_yolo26_merged.py` membangun ulang split di `/tmp` setiap kali dijalankan.
   - Agar Aturan 5 (split tetap untuk seluruh eksperimen) terpenuhi, `src/freeze_split.py` membekukan manifest hash MD5 + path relatif sumber ke `ml/kd/splits/{train,val,test,field_val,field_test}.txt` pada Fase 0 dan memverifikasi jumlah tepat (`14.237` train unik / `16.541` efektif dengan 3x upsampling lapangan, `3.144` val, `555` test; termasuk `800/150/120` negatif PlantDoc non-tomat).

3. **E5 (Pseudo-label) dilewati:**
   - Keempat sumber Kaggle (`yusuf_tomato`, `farukalam`, `v4`, `plantdoc`) tidak memiliki dataset daun tomat tanpa label terpisah. `plantdoc` sengaja difilter menjadi sampel negatif bukan tomat berlabel kosong (`[]`).
   - Menjalankan pseudo-label pada set train yang sama saat melatih teacher tidak menambah sinyal baru (prediksi teacher ≈ GT), sedangkan pseudo-label pada set test dilarang oleh Aturan kebocoran data. Oleh karena itu **E5 dilewati**, dengan konfigurasi `kd.e5_enabled: false`.

4. **Perbedaan augmentasi teacher vs student:**
   - Teacher YOLO26s/n dilatih menggunakan mosaic (`1.0`), mixup (`0.1`), random erasing (`0.3`), dan rotasi (`15.0°`).
   - Student FCOS menggunakan augmentasi yang seragam antar seluruh student (horizontal flip, color jitter ringan, scale/translate ringan) dan teacher dijalankan **online** pada batch student yang sudah diaugmentasi agar grid fitur P3–P5 dan GT box selalu sejajar. Perbedaan resep augmentasi ini dicatat sebagai batasan saat membandingkan mAP absolut.

5. **Penanganan gambar negatif berlabel kosong pada FCOS:**
   - Dataset gabungan memuat `800` train / `150` val / `120` test gambar negatif non-tomat (`labels/*.txt` kosong).
   - `data.py` mengembalikan tensor `boxes=zeros((0, 4), float32)` dan `labels=zeros((0,), int64)` tanpa memicu error `assert labels.min() >= 1` (yang hanya berlaku saat `len(labels) > 0`).
   - Loss distilasi dan `train.py` menjaga batch tanpa box positif tetap aman (tidak menghasilkan `NaN`), dan `evaluate.py` melaporkan False Positive Rate (FPR) negatif pada ambang `@0.35` dan `@0.65` setara audit `E4`.

6. **Offset kelas torchvision (background = 0):**
   - Urutan kelas kanonik adalah `0..9` (`ml/models/flutter/labels.txt`).
   - Di `torchvision` FCOS, kelas `0` dicadangkan untuk background, sehingga label `0..9` digeser menjadi `1..10` saat masuk model dan digeser balik `1..10 -> 0..9` sebelum masuk ke `evaluate.py`.

7. **Fase 6 (Domain shift):**
   - Menggunakan subset domain lapangan nyata yang sudah tersedia (`field_val=176`, `field_test=43` dari `farukalam` + `pd_*`, tempat YOLO26n turun dari `0.9580` ke `0.6080` mAP50), dilengkapi protokol korupsi sintetis deterministik (`brightness`, `blur`, `jpeg`, `noise`) yang dicatat ke `results/corruption_protocol.json`.

8. **Fase 7 (Base/Novel 7/3 dan runtime mobile LiteRT):**
   - Kelas **Novel (3 kelas):** `leaf_mold` (`val 234` / `test 39`), `spotted_spider_mites` (`val 322` / `test 44`), `target_spot` (`val 284` / `test 41`).
   - Kelas **Base (7 kelas):** `bacterial_spot`, `early_blight`, `healthy`, `late_blight`, `mosaic_virus` (hanya `17` instance test sehingga tetap di base untuk menghindari variansi tinggi), `septoria_spot`, `yellow_leaf_curl`.
   - Runtime target HP adalah **LiteRT (`.tflite`)** lewat `litert-torch` (fallback `ai-edge-torch`) agar konsisten dengan arsitektur aplikasi Android `tomasick/` (`tomasick/docs/ML-INTEGRATION.md`); ONNX dipakai sebagai format pemeriksaan perantara.

9. **Anggaran komputasi Kaggle (~30 jam GPU/minggu):**
   - Tuning hyperparameter KD (`lambda_feat`, `lambda_logit`, `temperature`) dijalankan dengan **1 seed (`0`) × 30 epoch** pada split `val`.
   - Konfigurasi terpilih dan baseline dijalankan penuh **3 seed (`0, 1, 2`) × 60–100 epoch** (`patience=12`), dengan logging CSV bertahap dan checkpoint resume agar aman terhadap batas waktu sesi Kaggle.

10. **Pemisahan lingkungan lokal vs Kaggle:**
    - Mesin pengembangan lokal (`~2 GB RAM`, tanpa GPU) **tidak pernah** memasang PyTorch/Ultralytics/timm atau menjalankan training/export. Validasi lokal hanya memakai `compileall` dan `unittest` pure-Python; seluruh eksekusi GPU dilakukan melalui `ml/kd/kaggle/run_kd.py`.

11. **Baseline Fase 1 teramati (split `val`, 2× Tesla T4) & paritas evaluator:**
    - Hasil `ml/kd/results/phase1_baselines.csv` (evaluasi evaluator tunggal pada `val` `3.144` gambar termasuk `150` negatif):
      - `teacher_yolo26s`: Ultralytics `mAP50=0.9519`, `mAP50:95=0.8956`; evaluator tunggal `mAP50=0.9397`, `mAP50:95=0.7440`, `neg_fpr_035=0.1267`, `neg_fpr_065=0.0333`, `9.96M` params, `22.47` GFLOPs, `19.37` MB, latensi FP32 `18.34 ms` / FP16 `24.72 ms`.
      - `comparator_yolo26n`: Ultralytics `mAP50=0.9467`; evaluator tunggal `mAP50=0.9275`, `mAP50:95=0.7534`, `neg_fpr_035=0.1067`, `neg_fpr_065=0.0400`, `2.54M` params, `5.89` GFLOPs, `5.19` MB, latensi FP32 `17.78 ms` / FP16 `24.77 ms`.
    - Pada audit Fase 1, `torchmetrics.detection.MeanAveragePrecision` bawaan memakai `max_detection_thresholds=[1, 10, 100]` sementara Ultralytics memakai `max_det=300` (berpengaruh ke `mAP50:95` evaluator tunggal). Uji di Kaggle menunjukkan menghapus `100` dari `max_detection_thresholds` membuat `torchmetrics` 1.9.0 (`pycocotools`) mengembalikan `-1.0` untuk `map`. `src/evaluate.py` kini mempertahankan default COCO `max_detection_thresholds=[1, 10, 100]` agar `mAP50:95` valid dan checkpoint terbaik tersimpan.
    - Untuk menyesuaikan sisa kuota GPU mingguan Kaggle (`14 jam 41 menit`) agar kedua kernel paralel dapat berjalan bersamaan dengan cadangan ~2 jam (~12,6 GPU-jam total), eksekusi paralel gelombang penuh menggunakan `10` epoch (`all_ghostnet`: `E1‖E2`, `E3‖E4`, `E6‖Adapt`, ~6,6 jam) dan `8` epoch (`all_backbones`: `mobilenetv3_large_100`, `resnet18`, `resnet50`, ~6,0 jam) dengan `val_interval=3` serta cosine LR annealing penuh hingga `0`.
