# Laporan Eksperimen: Knowledge Distillation YOLO26s → Detektor Backbone Ringan

> **Aturan pelaporan:** Seluruh angka pada dokumen ini **wajib** berasal dari berkas di `ml/kd/results/*.csv` dan `ml/kd/results/summary_tables.md` setelah eksperimen Kaggle selesai. Jangan pernah mengisi angka perkiraan.

## 1. Ringkasan Metode & Lingkungan

- **Teacher:** `YOLO26s` (`ml/kd/weights/teacher_yolo26s.pt`), dilatih dengan split beku dan hyperparameter `E4_merged_n_640`.
- **Pembanding on-device:** `YOLO26n` (`ml/models/pytorch/best.pt`).
- **Student:** `timm` (`features_only`, stride `8/16/32`) + FPN (`256` ch) + head `FCOS`.
- **Evaluator tunggal:** `torchmetrics.detection.MeanAveragePrecision` (IoU `0.50` dan `0.50:0.95`), ditambah audit False Positive Rate (FPR) pada `120` citra negatif bukan tomat.
- **Lingkungan eksekusi:** `TBD (isi dari results/env.txt)`.

## 2. Tabel Utama (Mean ± Std atas 3 Seed)

| ID | Model / Backbone | Metode KD | mAP@0.5 (Test) | mAP@0.5:0.95 (Test) | Retention vs YOLO26s | Retention vs YOLO26n | Neg FPR @0.35 / @0.65 | Params (M) | GFLOPs | Latency FP32 / FP16 (ms) | Retention / ms |
| :--- | :--- | :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `T` | `yolo26s` | Teacher | `TBD` | `TBD` | `1.000` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `C` | `yolo26n` | Pembanding | `TBD` | `TBD` | `TBD` | `1.000` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `E1` | `ghostnet_100` | Tanpa KD | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `E2` | `ghostnet_100` | Feature KD | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `E3` | `ghostnet_100` | Logit KD (dense) | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `E4` | `ghostnet_100` | E2 + E3 | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `E5` | — | Pseudo-label | `Dilewati` | `Dilewati` | — | — | — | — | — | — | — |
| `E1` | `mobilenetv3_large_100` | Tanpa KD | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `KD*` | `mobilenetv3_large_100` | Terbaik (dari ablasi) | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `E1` | `resnet18` | Tanpa KD | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `KD*` | `resnet18` | Terbaik (dari ablasi) | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `E1` | `resnet50` | Tanpa KD | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |
| `KD*` | `resnet50` | Terbaik (dari ablasi) | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` | `TBD` |

## 3. Evaluasi Hipotesis (H1–H5)

- **H1 (KD > Tanpa KD):** `TBD (isi setelah paired bootstrap/t-test E1 vs KD* dari results/summary_tables.md)`.
- **H2 (Feature + Logit > masing-masing):** `TBD`.
- **H3 (Adaptasi domain bergeser — Fase 6):** `TBD (isi dari results/adapt_*.csv)`.
- **H4 (Tambah kelas tanpa training via prototype — Fase 7):** `TBD (isi dari results/E6_*.csv)`.
- **H5 (Konsistensi lintas arsitektur & efisiensi per ms):** `TBD`.

## 4. AP per Kelas & Uji Signifikansi

- Kelas paling turun dibanding teacher: `TBD`.
- Uji signifikansi (`E1` vs konfigurasi KD terbaik pada 3 seed): `TBD`.
- Grafik terkait: `ml/kd/figures/`.

## 5. Adaptasi Domain Nyata & Korupsi Sintetis (Fase 6)

- Subset lapangan nyata (`field_test = 43` gambar): `TBD`.
- Few-shot fine-tuning (`k = 5, 10, 20`): `TBD`.

## 6. Student Adaptif & Benchmark Mobile Poco M5 (Fase 7)

- Split Base (7 kelas) vs Novel (3 kelas: `leaf_mold`, `spotted_spider_mites`, `target_spot`): `TBD`.
- Tabel `E6` (`k = 1, 5, 10` prototype vs fine-tuning head vs YOLO26n fine-tune): `TBD`.
- Paritas ekspor LiteRT (50 gambar): `TBD`.
- Benchmark Poco M5 (`results/mobile_benchmark.csv`): `TBD`.

## 7. Batasan & Langkah Lanjut

1. Perbedaan augmentasi pelatihan teacher (mosaic/mixup) vs student (flip/color jitter/scale ringan).
2. Alasan peniadaan E5: tidak tersedia dataset daun tomat tanpa label terpisah pada sumber data.
3. Keterbatasan adaptasi prototype pada kelas berlesi visual sangat mirip, objek novel yang gagal dilokalisasi detektor class-agnostic, serta selisih kuantisasi LiteRT.
4. Catat hasil negatif secara apa adanya bila salah satu hipotesis tidak terdukung.
