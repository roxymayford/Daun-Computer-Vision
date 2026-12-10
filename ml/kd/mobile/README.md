# Integrasi Mobile & Protokol Benchmark Poco M5 (Fase 7.4 – 7.5)

Dokumen ini merupakan spesifikasi teknis untuk integrasi model student adaptif hasil Knowledge Distillation ke aplikasi Android **Tomasick** (`tomasick/`), serta protokol pengukuran performa di perangkat target **Poco M5**. Pada branch riset `research/kd-lightweight-students`, kode aplikasi `tomasick/` tidak diubah; implementasi aplikasi dilakukan setelah hasil eksperimen Kaggle (`Fase 0–7`) tervalidasi.

## 1. Kontrak Runtime & Ekspor (`tomasick/docs/ML-INTEGRATION.md`)

- **Runtime target:** **LiteRT (`.tflite`)**, selaras dengan pipeline `tomasick` yang sudah menggunakan interpreter LiteRT (`assets/models/best.tflite`, input RGB `float32` `[1, 3, 640, 640]` skala `0..1`).
- **Model pembanding bawaan:** `YOLO26n` (`E4_merged_n_640`, `w8a32`, `2.69 MB`, output `end2end` `(1, 300, 6)`).
- **Model student adaptif (`E6`):**
  - Diekspor dari `src/export.py` **tanpa post-processing/NMS** pada input statis `[1, 3, 640, 640]`.
  - Keluaran mentah per level FPN (`P3..P7`, stride `8, 16, 32, 64, 128`):
    1. `boxes`: regresi koordinat `[1, 4, H_l, W_l]`
    2. `objectness`: logit objek class-agnostic `[1, 1, H_l, W_l]`
    3. `embeddings`: vektor fitur ternormalisasi L2 `[1, 128, H_l, W_l]`
  - Decode kotak, sigmoid objectness, NMS, dan pencocokan cosine similarity dengan bank prototype dijalankan di lapisan domain Dart (`tomasick/`).

## 2. Spesifikasi Fitur di Aplikasi (Fase 7.4)

Seluruh antarmuka fitur baru mengikuti sistem desain 3 token ketat (`charcoal` `#1E1E1C`, `sand` `#D8CBB3`, `hotPink` `#FF3D8B`), border hairline `sand.withAlpha(0x38)`, keluarga font `Helvetica`, dan aturan visual "hanya tomat" di `tomasick/docs/DESIGN.md`, serta skema database Drift (`tomasick.sqlite`) di `tomasick/docs/DATA-MODEL.md`.

### 2.1 Alur "Tambah Kelas Baru" (Tanpa Training)
1. Pengguna memberi nama kelas baru (misalnya penyakit lokal atau kultivar tertentu).
2. Pengguna mengambil **3–10 foto** daun.
3. Detektor class-agnostic menampilkan proposal bounding box (atau pengguna memilih/menggambar ulang kotak daun).
4. Aplikasi mengekstrak vektor embedding `128-d` pada lokasi pusat kotak hasil NMS, menghitung rata-rata lalu menormalisasi L2 menjadi **prototype kelas**, dan menyimpannya secara lokal.
5. Menambah kelas baru **tidak pernah mengubah prototype kelas lain**.

### 2.2 Bank Prototype Berversi (`prototype_bank`)
Disimpan di SQLite Drift (`tomasick.sqlite`) atau JSON terstruktur per versi model:
- Kolom/field: `class_id`, `display_name`, `model_id`, `model_version`, `prototype_vec` (128 float L2-normal), `sample_count`, `created_at`, `needs_recapture` (bool), dan daftar `crops` contoh (`image_path`, `[x1, y1, x2, y2]`).
- Mendukung aksi: lihat daftar kelas, ganti nama, hapus, serta ekspor/impor JSON bank prototype.
- **Klasifikasi:** hitung cosine similarity antara embedding deteksi dan seluruh prototype aktif pada versi model saat ini. Jika `max_similarity < tau` (ambang τ yang disetel hanya pada `val`), tampilkan status **"Tidak dikenal"** dengan tombol ajakan **"Tambah kelas baru"**.
- **Hitung ulang saat ganti model:** ketika model aktif berganti (`model_id` / `model_version` berbeda), aplikasi menghitung ulang seluruh prototype dari `crops` contoh menggunakan model baru di background (tanpa training dan tanpa foto ulang). Kelas tanpa crop contoh ditandai **`needs_recapture` ("Perlu foto ulang")**.

### 2.3 Penggantian Model (Model Switcher)
- Daftar model tersedia dibaca dari `models.json`:
  ```json
  {
    "models": [
      {
        "model_id": "yolo26n-e4",
        "name": "YOLO26n (Bawaan Cepat)",
        "version": "1.0.0",
        "runtime": "litert",
        "input_size": 640,
        "supports_custom_classes": false,
        "bundled_asset": "assets/models/best.tflite",
        "base_classes": ["bacterial_spot", "early_blight", "healthy", "late_blight", "leaf_mold", "mosaic_virus", "septoria_spot", "spotted_spider_mites", "target_spot", "yellow_leaf_curl"]
      },
      {
        "model_id": "ghostnet100-e6",
        "name": "GhostNet-1.0 Adaptif (KD)",
        "version": "1.0.0",
        "runtime": "litert",
        "input_size": 640,
        "supports_custom_classes": true,
        "bundled_asset": "assets/models/student_ghostnet100_e6.tflite",
        "base_classes": ["bacterial_spot", "early_blight", "healthy", "late_blight", "mosaic_virus", "septoria_spot", "yellow_leaf_curl"]
      }
    ]
  }
  ```
- **Model bawaan** (`YOLO26n` dan student adaptif utama) ditanam di aset APK dan disalin ke penyimpanan internal aplikasi pada peluncuran pertama agar langsung bekerja offline.
- **Import / pembaruan tanpa build APK:** mendukung import paket `.zip` via file picker atau unduhan URL berisi file `.tflite` + `manifest.json` + SHA-256 `checksum`. Sebelum diaktifkan, aplikasi memvalidasi: (1) kecocokan checksum SHA-256, (2) ukuran input & versi di manifest valid, dan (3) **1 inferensi percobaan** berhasil pada gambar uji sintetis.
- **Swap tanpa memutus kamera:** model baru dimuat di background isolate dengan indikator progres; kamera tetap berjalan memakai model lama sampai model baru siap, lalu pointer interpreter ditukar dan model lama langsung di-dispose dari memori.
- **Pemberitahuan YOLO26n:** karena `YOLO26n` tidak memiliki embedding head (`supports_custom_classes: false`), saat `YOLO26n` dipilih hanya 10 kelas bawaannya yang aktif dan pengguna diberi keterangan bahwa kelas buatan sendiri hanya aktif pada model student adaptif.

## 3. Protokol Benchmark di Perangkat Poco M5 (Fase 7.5)

Ukur `YOLO26n` (`best.tflite`) dan tiap student terpilih (`ghostnet_100`, `resnet18`, dst.) dengan prosedur identik pada Poco M5, lalu simpan ke `ml/kd/results/mobile_benchmark.csv`:

| Kolom CSV | Definisi Pengukuran |
| :--- | :--- |
| `model_id` | Pengenal model (`yolo26n-e4`, `ghostnet100-e6`, `resnet18-e6`, dst.) |
| `quantization` | Varian kuantisasi (`fp32`, `fp16`, `w8a32`, `int8`) |
| `model_mb` | Ukuran berkas `.tflite` di disk (MB) |
| `latency_mean_ms` | Rata-rata waktu inferensi per frame dari **100 frame** setelah **20 frame warmup** |
| `latency_p95_ms` | Persentil ke-95 waktu inferensi dari 100 frame tersebut |
| `peak_rss_mb` | Memori puncak proses aplikasi saat live scan (`dumpsys meminfo`) |
| `add_class_k5_ms` | Waktu total menambah 1 kelas novel dari `k = 5` foto crop hingga prototype tersimpan |
| `switch_cold_ms` | Waktu ganti model pertama kali (ekstraksi aset + init interpreter + hitung ulang) |
| `switch_warm_ms` | Waktu ganti model berikutnya dari penyimpanan lokal |
| `recompute_50_crops_ms` | Waktu hitung ulang prototype untuk **50 crop contoh** saat ganti model |
| `camera_eval_acc` | Akurasi top-1 pada set uji mini yang difoto langsung lewat kamera Poco M5 |

### Batasan Jujur yang Wajib Dilaporkan
1. Kelas novel yang memiliki gejala visual sangat mirip (misalnya bercak awal vs bercak septoria) tetap rentan tumpang tindih pada ruang embedding 128-d.
2. Objek novel yang bentuk daunnya tidak terdeteksi oleh kepala lokalisasi class-agnostic tidak dapat diklasifikasikan oleh prototype bank.
3. Penurunan akurasi akibat kuantisasi `fp16` / `int8` dibanding model `PyTorch FP32`.
