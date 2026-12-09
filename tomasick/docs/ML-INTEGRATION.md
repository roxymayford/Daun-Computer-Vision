# Integrasi Model Machine Learning: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Kontrak integrasi antara berkas model YOLO26n dan kode aplikasi Flutter |
| Status | Final |
| Versi | 1.1 (9 Desember 2026) |
| Dokumen Terkait | [Arsitektur](ARCHITECTURE.md), [README Monorepo](../../README.md), [Tabel Eksperimen ML](../../ml/docs/experiments.md), metadata di `best.tflite` |

## 1. Model Terpilih

| Item | Nilai |
| :--- | :--- |
| Arsitektur | Ultralytics YOLO26n, run `E4_merged_n_640` (bobot awal COCO) |
| Versi Ultralytics | `8.4.227` |
| Dataset pelatihan | Gabungan 4 sumber Kaggle sebanyak `17.936` gambar unik (`14.237` train unik atau `16.541` efektif, `3.144` val, `555` test), mencakup `1.070` citra negatif selain tomat PlantDoc dan upsampling 3x foto lapangan ([EDA & Hyperparameter](../../ml/docs/eda_and_hyperparameters.md)) |
| Berkas di aplikasi | `best.tflite` varian `tflite_e2e_w8a32` (arsitektur tanpa NMS, bobot INT8, aktivasi FP32) |
| Ukuran berkas | `2.69 MB` (`2.822.037` byte) |
| Sumber berkas | `ml/models/flutter/best.tflite` dan `labels.txt` |
| Varian cadangan | `ml/models/flutter/variants/best_e2e_fp32.tflite` (`9.41 MB`) apabila kuantisasi `w8a32` bermasalah pada delegate perangkat |
| Lisensi | `AGPL 3.0` sesuai metadata bawaan model |

## 2. Perintah Export (Reproduksi)

```python
from ultralytics import YOLO
YOLO("best.pt").export(format="litert", quantize="w8a32", imgsz=640)  # end2end default YOLO26 -> (1, 300, 6)
```

Kuantisasi `int8` penuh tidak dipakai karena menurunkan akurasi lebih besar dibanding FP32. Varian output mentah `(1, 14, 8400)` hanya dipakai jika jalur custom membutuhkan perhitungan NMS manual.

## 3. Kontrak Tensor

| Komponen | Nilai | Status Verifikasi |
| :--- | :--- | :--- |
| Dimensi input | `640x640x3` RGB `float32`, skala `pixel / 255.0` tanpa pengurangan mean atau deviasi standar | Terverifikasi dari konfigurasi pelatihan |
| Layout input | NCHW `(1, 3, 640, 640)` bertipe `float32` | Terkonfirmasi dari log export Kaggle (`litert_torch 0.10.0`) dan `LiteRtModel.kt` |
| Bentuk output | `(1, 300, 6)` bertipe `float32` dengan urutan `[x1, y1, x2, y2, score, class_id]` | Terverifikasi dari validasi export |
| Skala koordinat output | Piksel ruang `640` yang dipetakan oleh plugin ke koordinat bingkai asli dan ternormalisasi `0` sampai `1` | Terverifikasi di `ultralytics_yolo 0.8.1` |
| Langkah NMS | Tidak diperlukan karena head sudah berarsitektur `end2end` | Terverifikasi |
| Metadata tertanam | `metadata.json` di dalam `.tflite` berisi `task=detect`, `imgsz=[640, 640]`, `end2end=true`, `names{0..9}` | Terverifikasi |

## 4. Pra Pemrosesan Citra

| Tahap | Jalur Plugin (Utama) | Jalur Custom (Cadangan) |
| :--- | :--- | :--- |
| Orientasi | Ditangani plugin mengikuti rotasi sensor kamera | Terapkan rotasi EXIF sebelum resize |
| Resize | Letterbox ke `640x640` oleh plugin | Letterbox `640x640` dengan padding abu `114` |
| Ruang warna | RGB | Konversi YUV atau JPEG ke RGB |
| Normalisasi | Ditangani plugin | Pembagian piksel dengan `255.0` |

## 5. Peta Label (`labels.txt`)

| `class_id` | Label (`labels.txt`) | Nama Bahasa Indonesia (UI) |
| ---: | :--- | :--- |
| 0 | `bacterial_spot` | Bercak bakteri |
| 1 | `early_blight` | Bercak kering (early blight) |
| 2 | `healthy` | Sehat |
| 3 | `late_blight` | Hawar daun (late blight) |
| 4 | `leaf_mold` | Kapang daun |
| 5 | `mosaic_virus` | Virus mosaik |
| 6 | `septoria_spot` | Bercak septoria |
| 7 | `spotted_spider_mites` | Tungau laba laba |
| 8 | `target_spot` | Bercak target |
| 9 | `yellow_leaf_curl` | Keriting daun kuning (TYLCV) |

Aturan konsistensi: urutan indeks pada `labels.txt`, metadata di dalam `best.tflite`, serta field `class_id` di `assets/data/diseases.json` wajib identik dan diverifikasi otomatis oleh uji unit. Perubahan peta label memerlukan pelatihan ulang dan sinkronisasi penuh antar dokumen.

## 6. Ambang Keyakinan & Penanganan Ketidakpastian

Seluruh parameter runtime dikelola pada berkas `assets/config/app_config.json`:

```json
{
  "model_asset": "assets/models/best.tflite",
  "model_version": "yolo26n-E4_merged_640-e2e-w8a32-2026-12-05",
  "plugin_conf_threshold": 0.35,
  "tier_confident_min": 0.65,
  "tier_uncertain_min": 0.35,
  "live_max_fps": 10,
  "live_stabilizer_window_ms": 1000,
  "max_candidates": 2
}
```

| Aturan | Penjelasan |
| :--- | :--- |
| Ambang plugin | Disamakan dengan `tier_uncertain_min` (`0.35`) agar kandidat Kurang yakin tetap diteruskan ke aplikasi |
| Ambang IoU | Tidak dipakai karena model berjalan tanpa NMS |
| Pengelompokan tier | Mengacu pada `FR08` menggunakan skor hasil utama setelah aturan prioritas `FR09` |
| Ringkasan banyak kotak | Diterapkan pada kelas domain `ResultSummarizer` |
| Dasar pemilihan angka | Puncak F1 validasi `E4` berada di `0.513` (`0.93`); nilai `0.65` dan `0.35` dipilih sebagai titik awal konservatif penekan deteksi palsu dan disetel ulang menggunakan set foto lapangan |

## 7. Target Latensi di Perangkat Uji (Poco M5)

| Metrik | Target | Catatan |
| :--- | :--- | :--- |
| FPS kamera langsung | Minimal 8 FPS (batas 10 FPS) | Mengacu target `G01` |
| Latensi analisis foto diam | Maksimal 1 detik | Mengacu target `G02` |
| Referensi CPU offline | `159.75 ms` per gambar pada CPU Colab (`E3`) | Angka perangkat nyata dicatat pada tugas `T7.4` |

Delegate default memakai CPU XNNPACK (`useGpu: false`) untuk menjaga kompatibilitas graf kuantisasi `w8a32` dan `end2end` pada GPU Mali perangkat menengah; perbandingan performa langsung dicatat pada `TCP7`.

## 8. Versi & Pembaruan Model

* Model dibundel langsung di dalam APK agar aplikasi berjalan penuh offline; pembaruan model dilakukan lewat rilis APK versi baru.
* Nilai `model_version` dari `app_config.json` dicatat di tiap baris riwayat pemindaian dan ditampilkan di layar Tentang (`SCR11`).
* Penggantian berkas model wajib disertai pengujian ulang paritas, uji kualitas lapangan, serta pembaruan `model_version`.

## 9. Uji Paritas Python vs Perangkat Android

1. Validasi Python lewat `YOLO("best.tflite").val(data=..., split="test")` menuntut `mAP50` tidak turun lebih dari `0.03` dibanding `.pt` (`G07`). Hasil `E4_merged_n_640` mencapai `0.9526` dibanding `0.9580` pada `merged_test` (selisih `0.0054` lebih rendah, lolos) dan `0.9995` pada `v4_test`.
2. Pengujian paritas perangkat memakai 20 foto acuan (`test/fixtures/parity/`) beserta `expected.json` dari `YOLO("best.tflite").predict(conf=0.35)`.
3. Integration test di Poco M5 menjalankan `YOLO.predict` pada 20 foto tersebut dan dinyatakan lolos bila minimal 19 dari 20 foto menghasilkan kelas utama identik dengan selisih skor maksimal `0.05`.

## 10. Pertanyaan Teknis yang Sudah Terjawab

| Nomor | Pertanyaan Teknis | Keputusan Terverifikasi |
| :--- | :--- | :--- |
| 1 | Layout input dan skala koordinat output | Terverifikasi pada `ultralytics_yolo 0.8.1` (`LiteRtModel.kt`, `ObjectDetector.kt`, `Predictor.kt`): input NCHW `(1, 3, 640, 640)` (`args_0`) dan output `(1, 300, 6)` (`output_0`) dikenali otomatis (`inputUsesNchw = true`, `postprocessEndToEnd` tanpa NMS). |
| 2 | Pembatasan FPS langsung pada plugin | Terverifikasi pada `YOLOStreamingConfig` yang mendukung `maxFPS: 10` dan `inferenceFrequency: 10` di sisi native (`YOLOView.kt`), dipadukan pembatas `FpsThrottler` di Dart (`10 FPS`). |
| 3 | Pilihan delegate di Poco M5 | Setelan awal aman menggunakan CPU XNNPACK (`useGpu: false`) agar menghindari kendala driver Mali pada graf `w8a32`, lalu dievaluasi ulang dalam `TCP7`. |
