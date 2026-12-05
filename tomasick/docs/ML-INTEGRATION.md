# ML-INTEGRATION — tomasick

| Header | Isi |
|---|---|
| Tujuan | Kontrak antara file model dan kode app |
| Status | final |
| Versi | 1.0 (2026-12-05) |
| Dirujuk | `ARCHITECTURE.md`, `../../README.md`, `../../ml/docs/experiments.md`, metadata di `best.tflite` |

## 1. Model terpilih

| Item | Nilai |
|---|---|
| Arsitektur | Ultralytics YOLO26n, run `E4_merged_n_640` (pretrained COCO) |
| Ultralytics | 8.4.227 |
| Dataset | Gabungan 4 sumber Kaggle (`17.936` gambar unik: `14.237` unik / `16.541` efektif `train`, `3.144` `val`, `555` `test`; termasuk `800`/`150`/`120` citra negatif non-tomat PlantDoc & *upsampling* 3x foto lapangan); detail di `../../ml/docs/eda_and_hyperparameters.md` |
| File app | `best.tflite` = varian `tflite_e2e_w8a32` (NMS-free / `end2end`, weight int8, aktivasi float32) |
| Ukuran | 2.69 MB (2 822 037 byte) |
| Sumber file | `ml/models/flutter/best.tflite` + `labels.txt` |
| Fallback | `variants/best_e2e_fp32.tflite` (9.41 MB) bila w8a32 bermasalah di delegate |
| Lisensi | AGPL-3.0 (metadata model) |

## 2. Export (sudah dilakukan, untuk reproduksi)

```python
from ultralytics import YOLO
YOLO("best.pt").export(format="litert", quantize="w8a32", imgsz=640)  # end2end default YOLO26 → (1,300,6)
```

`int8` penuh tidak dipakai (turun 1.72 poin mAP50-95 vs FP32). Raw head `(1,14,8400)` hanya dipakai jika jalur custom butuh NMS sendiri.

## 3. Kontrak tensor

| Item | Nilai | Status |
|---|---|---|
| Input shape | 640×640×3 RGB float32, nilai `pixel/255` (tanpa mean/std) | README training |
| Layout input | NCHW `(1, 3, 640, 640)` `float32` | Terkonfirmasi dari log export Kaggle (`litert_torch 0.10.0`); jalur plugin tidak terpengaruh |
| Output | `(1, 300, 6)` `float32`: `[x1, y1, x2, y2, score, class_id]` | Terverifikasi (experiments.md dan log export Kaggle) |
| Skala koordinat output | Piksel 640 (README) atau ternormalisasi 0–1 | Verifikasi di M1 bila memakai fallback custom |
| NMS | Tidak perlu (end2end) | — |
| Metadata tertanam | `metadata.json` di dalam `.tflite`: `task=detect`, `imgsz=[640,640]`, `end2end=true`, `names{0..9}` | Terverifikasi |

## 4. Preprocessing

| Langkah | Jalur plugin (utama) | Jalur custom (fallback) |
|---|---|---|
| Orientasi | Ditangani plugin (rotasi sensor) | Terapkan EXIF/rotasi sensor sebelum resize |
| Resize | Letterbox 640 oleh plugin | Letterbox 640, padding abu (114) |
| Warna | RGB | YUV/JPEG → RGB |
| Normalisasi | Plugin | `/255.0` |

## 5. Label map

| class_id | label (`labels.txt`) | Nama Indonesia (UI) |
|---|---|---|
| 0 | `bacterial_spot` | Bercak bakteri |
| 1 | `early_blight` | Bercak kering (early blight) |
| 2 | `healthy` | Sehat |
| 3 | `late_blight` | Hawar daun (late blight) |
| 4 | `leaf_mold` | Kapang daun |
| 5 | `mosaic_virus` | Virus mosaik |
| 6 | `septoria_spot` | Bercak septoria |
| 7 | `spotted_spider_mites` | Tungau laba-laba |
| 8 | `target_spot` | Bercak target |
| 9 | `yellow_leaf_curl` | Keriting daun kuning (TYLCV) |

Aturan: `labels.txt`, metadata model, dan `diseases.json` (`class_id`) harus identik urutannya. Dicek oleh unit test (TESTING). Mengubah label map = perubahan terlarang tanpa persetujuan.

## 6. Threshold dan ketidakpastian

Disimpan di `assets/config/app_config.json`:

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

| Aturan | Isi |
|---|---|
| Ambang plugin | = `tier_uncertain_min` (0.35) agar deteksi Kurang yakin tetap diterima app |
| IoU | Tidak dipakai (end2end tanpa NMS) |
| Tier | Lihat FR-08; skor acuan = skor hasil utama setelah FR-09 |
| Ringkasan multi-kotak | FR-09, FR-10 diimplementasi di `ResultSummarizer` |
| Asal angka | 0.513 = puncak F1 split valid E4 (0.93); 0.65/0.35 = titik awal konservatif anti-FP, **disetel ulang** dari set foto lapangan (TC kualitas) |

## 7. Target latensi di Poco M5

| Metrik | Target | Catatan |
|---|---|---|
| FPS live | ≥ 8 (cap 10) | G-01 |
| Latensi foto diam | ≤ 1 s | G-02 |
| Referensi | 159.75 ms/img CPU Colab (bukan HP) | Angka HP: TBD (diisi dari TC performa di Poco M5) |

Delegate: GPU dulu, fallback CPU (XNNPACK) bila GPU gagal/lebih lambat. Pilihan dicatat di log.

## 8. Versi dan update model

- Model dibundel di APK (offline). Update = rilis APK baru.
- `model_version` di `app_config.json` disimpan di setiap baris scan dan ditampilkan di SCR-11.
- Mengganti model wajib: ulang uji parity (§9) + TC kualitas + naikkan `model_version`.

## 9. Uji parity Python vs on-device

1. Python: `YOLO("best.tflite").val(data=..., split="test")` → mAP50 harus ≥ `.pt` − 0.03 (G-07). Status saat ini (`E4_merged_n_640`): `0.9526` vs `0.9580` di `merged_test` (selisih `-0.0054`, lolos); `0.9995` pada `v4_test`.
2. Siapkan 20 foto acuan (`test/fixtures/parity/`) + `expected.json` dari `YOLO("best.tflite").predict(conf=0.35)`.
3. Integration test di Poco M5 menjalankan `YOLO.predict` pada 20 foto itu.
4. Lulus bila: kelas hasil utama sama pada ≥ 19/20 foto dan selisih skor ≤ 0.05.

## 10. Open Questions

| # | Pertanyaan | Status / Rencana |
|---|---|---|
| 1 | Layout input (NCHW vs NHWC) dan skala koordinat output | **Terjawab (T1.3):** terverifikasi di `ultralytics_yolo 0.8.1` (`LiteRtModel.kt`, `ObjectDetector.kt`, `Predictor.kt`). Input model NCHW `(1, 3, 640, 640)` (`args_0`) dan output end2end `(1, 300, 6)` (`output_0`) otomatis dikenali plugin (`inputUsesNchw = true`, `postprocessEndToEnd` tanpa NMS). `best.tflite` memuat `metadata.json` (`imgsz=[640,640]`, `end2end=true`, `names{0..9}`), dan plugin mengekspos `boundingBox` (piksel frame asli) serta `normalizedBox` (`0.0..1.0` relatif frame tegak). |
| 2 | Pembatasan FPS live di plugin | **Terjawab (T1.3):** terverifikasi di `YOLOStreamingConfig` (`ultralytics_yolo 0.8.1`) mendukung `maxFPS: 10` dan `inferenceFrequency: 10` secara native (`YOLOView.kt` throttling nanodetik), serta dipadukan dengan `FpsThrottler` di sisi Dart (`10 FPS`) sebagai batas keras. |
| 3 | Delegate tercepat di Poco M5 (GPU vs CPU) untuk w8a32 | Default aman `useGpu: false` (CPU XNNPACK) untuk model `w8a32` + `end2end` agar menghindari crash/inisialisasi GPU driver Mali-G57 (`LiteRtModel.kt` mencatat graf int8/end2end sering gagal di delegate GPU); perbandingan performa GPU vs CPU diverifikasi lagi saat TC-P7 di Poco M5 |
