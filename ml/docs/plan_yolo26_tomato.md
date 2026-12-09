# Rencana Pipeline: Deteksi Penyakit Daun Tomat dengan YOLO26 (Data hingga Export)

Dataset awal: Roboflow `tomato-leaf-diseases-0n4pp / tomato-n9beu`, versi 4 (kemudian diperluas pada iterasi `E4` menjadi gabungan 4 sumber Kaggle sebanyak `17.936` gambar unik).
Komputasi: Google Colab atau Kaggle GPU T4.
Output akhir: `best.pt` beserta model export (`ONNX` dan LiteRT `.tflite`) yang sudah divalidasi.

## 0. Keputusan yang Sudah Dikunci

| Hal | Keputusan | Alasan Singkat |
| :--- | :--- | :--- |
| Task | Deteksi objek | Dataset memiliki bounding box |
| Model | Ultralytics **YOLO26**, bobot bawaan COCO | Pipeline pelatihan sampai export berjalan mulus |
| Checkpoint awal | `yolo26s.pt` | Seimbang antara kecepatan dan akurasi, naik ke `m` jika perlu |
| Format dataset | `yolov8` (`txt` dan `data.yaml`) | Dibaca langsung oleh Ultralytics tanpa konversi dari VOC |
| Resolusi awal | 640 | Dinaikkan ke 800 atau 960 bila lesi daun berukuran kecil |
| Alternatif pembanding | RF DETR Small (opsional, format `coco`) | Lisensi Apache 2.0, kuat pada domain baru |
| Metrik utama | `mAP50:95`, diikuti `mAP50` dan recall tiap kelas | `mAP50:95` lebih ketat menilai presisi bounding box |
| Target deployment | Aplikasi Android (format LiteRT `.tflite`) | Kandidat model: `yolo26n` dan `yolo26s`, lihat bagian 10b |

Catatan lisensi: YOLO26 memakai lisensi `AGPL 3.0`. Untuk keperluan tugas mata kuliah ini hal tersebut tidak menjadi kendala. Apabila suatu saat dirilis secara komersial, tinjau ulang lisensi Ultralytics atau pertimbangkan alternatif seperti RF DETR (Apache 2.0 untuk ukuran Nano sampai Large).

## 1. Aturan Eksekusi Pipeline

1. Ambil keputusan teknis secara mandiri dan catat asumsi pada akhir laporan.
2. API key hanya diambil dari secrets lingkungan eksekusi (`userdata.get` atau secret platform), tidak pernah ditulis langsung ke kode sumber.
3. Split **test hanya dipakai sekali** pada tahap evaluasi akhir. Seluruh keputusan penyetelan parameter memakai split `valid`.
4. Seluruh eksperimen dicatat pada tabel (bagian 8).
5. Seluruh artefak penting disimpan ke penyimpanan persisten setiap tahap selesai.
6. Semua langkah disusun sebagai skrip yang dapat dijalankan ulang dari awal.

## 2. Pengaturan Lingkungan Colab

1. Aktifkan `Runtime > Change runtime type > T4 GPU`.
2. Tambahkan secret `ROBOFLOW_API_KEY` pada panel kunci di sidebar kiri dan aktifkan akses notebook.

```python
!nvidia-smi
!pip install -q "ultralytics[export-litert]" roboflow   # extra export-litert dipasang di awal supaya export ke Android tidak bentrok dengan PyTorch

from google.colab import drive, userdata
drive.mount("/content/drive")

PROJECT = "/content/drive/MyDrive/tomato_yolo/runs"   # checkpoint tersimpan di Drive
import os; os.makedirs(PROJECT, exist_ok=True)
```

Dataset disimpan di disk lokal `/content` agar pembacaan cepat, sedangkan hasil pelatihan diarahkan ke Drive supaya aman ketika runtime terputus.

## 3. Pengunduhan Dataset

```python
from roboflow import Roboflow

rf = Roboflow(api_key=userdata.get("ROBOFLOW_API_KEY"))
ds = (rf.workspace("tomato-leaf-diseases-0n4pp")
        .project("tomato-n9beu")
        .version(4)
        .download("yolov8", location="/content/dataset"))
DATA = f"{ds.location}/data.yaml"
print(DATA)
```

Jika Ultralytics melaporkan dataset tidak ditemukan, ubah path pada `data.yaml` menjadi path absolut (lihat bagian 13).

## 4. Audit Data (Wajib Dijalankan)

Tujuan utama tahap ini adalah menemukan kendala data sebelum membuang waktu komputasi GPU.

```python
import glob, collections, yaml

cfg = yaml.safe_load(open(DATA))
names = cfg["names"]
for split in ["train", "valid", "test"]:
    files = glob.glob(f"{ds.location}/{split}/labels/*.txt")
    cnt = collections.Counter()
    for f in files:
        for line in open(f):
            if line.strip():
                cnt[int(line.split()[0])] += 1
    print(split, "| gambar:", len(files), "| instance per kelas:",
          {names[k]: v for k, v in sorted(cnt.items())})
```

Pemeriksaan yang wajib dilakukan beserta tindakannya:

| Temuan | Tindakan |
| :--- | :--- |
| Kelas dengan instance sangat sedikit | Catat sebagai risiko, pantau recall kelas tersebut, tambah sampel bila memungkinkan |
| Ketimpangan berat antar kelas | Pantau metrik tiap kelas saat evaluasi tanpa hanya mengandalkan rata rata |
| Gambar berlabel kosong terlalu banyak | Periksa apakah memang gambar latar negatif atau label yang hilang |
| Gambar identik muncul di `train` dan `valid`/`test` | Bersihkan dengan deduplikasi MD5 agar metrik tidak palsu akibat kebocoran data |
| Bounding box keliru atau bergeser | Periksa visual 20 sampel acak pada tiap kelas |

Pemeriksaan visual cepat:

```python
from ultralytics.utils.plotting import plot_labels  # atau buka labels.jpg dari folder hasil train
```

Setelah pelatihan pertama selesai, berkas `labels.jpg` dan `train_batch*.jpg` di folder run turut memperlihatkan distribusi kelas serta contoh augmentasi.

## 5. Pelatihan Baseline (`E0`)

```python
from ultralytics import YOLO

model = YOLO("yolo26s.pt")
model.train(
    data=DATA,
    epochs=100,
    imgsz=640,
    batch=16,
    patience=20,       # early stopping
    seed=0,
    workers=2,
    cache=True,        # percepat data loading kalau RAM cukup, matikan kalau RAM penuh
    project=PROJECT,
    name="E0_s_640",
    plots=True,
)
```

Apabila runtime terputus di tengah jalan:

```python
YOLO(f"{PROJECT}/E0_s_640/weights/last.pt").train(resume=True)
```

## 6. Evaluasi & Analisis Error

Gunakan split **valid** sebagai dasar pengambilan keputusan:

```python
best = YOLO(f"{PROJECT}/E0_s_640/weights/best.pt")
m = best.val(data=DATA, split="val", imgsz=640)
print("mAP50:", m.box.map50, "| mAP50-95:", m.box.map)
for i, v in enumerate(m.box.maps):
    print(names[i], round(float(v), 3))
```

Berkas yang dianalisis pada folder hasil run:

* `results.csv` dan `results.png`: memantau loss dan mAP tiap epoch. Jika loss train turun tetapi mAP valid stagnan atau menurun, berarti terjadi overfitting.
* `confusion_matrix_normalized.png`: mengidentifikasi pasangan penyakit yang sering tertukar.
* `PR_curve.png` dan `F1_curve.png`: mengevaluasi kualitas tiap kelas serta menentukan ambang confidence terbaik.
* Prediksi yang keliru pada gambar valid: memilah apakah kegagalan berasal dari miss (recall rendah), salah kelas, atau kotak terlalu longgar.

Hasil analisis menentukan arah iterasi pada bagian 7.

## 7. Iterasi Eksperimen (Ubah Satu Variabel per Run)

Urutan prioritas dari langkah yang paling berdampak terhadap performa:

1. **Perbaikan data** (pelabelan keliru, pencegahan kebocoran data, penguatan kelas langka). Langkah ini umumnya jauh lebih efektif daripada mengganti arsitektur model.
2. **Resolusi:** apabila lesi bercak kecil sulit terbaca atau recall rendah, coba `imgsz=800` lalu `960`.
3. **Ukuran model:** bandingkan `yolo26s` dengan `yolo26m` dan `yolo26n`.
4. **Augmentasi** sesuai kondisi kebun: variasikan kecerahan (`hsv_v`), rotasi, balik gambar, serta blur jika data latih didominasi latar polos.
5. **Jumlah epoch dan patience:** tambah epoch jika kurva mAP masih terus menanjak pada akhir pelatihan.
6. **Pembanding RF DETR** (opsional): pasang `rfdetr`, unduh dataset berformat `coco`, lalu bandingkan di split valid yang sama.

Contoh skrip eksperimen:

```python
for name, weights, sz in [("E1_s_800", "yolo26s.pt", 800),
                          ("E2_m_640", "yolo26m.pt", 640),
                          ("E3_n_640", "yolo26n.pt", 640)]:
    YOLO(weights).train(data=DATA, epochs=100, imgsz=sz, batch=16,
                        patience=20, seed=0, project=PROJECT, name=name)
```

Jika terjadi kehabisan memori CUDA di GPU T4, turunkan `batch` menjadi `8` atau atur `batch=-1` untuk penyesuaian otomatis.

## 8. Tabel Eksperimen

| ID | Model | `imgsz` | Perubahan | `mAP50` (val) | `mAP50:95` (val) | Kelas Terlemah | Catatan |
| :--- | :--- | ---: | :--- | ---: | ---: | :--- | :--- |
| `E0` | `yolo26s` | 640 | Baseline | 0.9966 | 0.8768 | `late_blight` | Tercatat di `experiments.md` |
| `E1` | `yolo26s` | 800 | Resolusi naik | 0.9961 | 0.8940 | `leaf_mold` | Tercatat di `experiments.md` |
| `E2` | `yolo26m` | 640 | Model lebih besar | N/A | N/A | N/A | Dilewati karena terlalu berat untuk Android |
| `E3` | `yolo26n` | 640 | Kandidat mobile awal | 0.9860 | 0.8765 | `late_blight` | Digantikan oleh `E4` |
| `E4` | `yolo26n` | 640 | Dataset gabungan 4 sumber | 0.9467 | 0.8943 | `mosaic_virus` | Pemenang aktif deployment (`E4_merged_n_640`) |

**Aturan memilih pemenang:** ambil model **terkecil** yang selisih `mAP50:95` masih dalam kisaran 1 poin dari model terbaik. Model kecil jauh lebih ringan saat export dan inferensi di ponsel.

## 9. Model Final & Penentuan Ambang

1. Evaluasi model pemenang pada split **test** satu kali saja:

```python
final = YOLO(f"{PROJECT}/<NAMA_RUN_PEMENANG>/weights/best.pt")
mt = final.val(data=DATA, split="test", imgsz=<IMGSZ_PEMENANG>)
print("TEST mAP50:", mt.box.map50, "| mAP50-95:", mt.box.map)
```

2. Ambil nilai ambang confidence rujukan dari puncak `F1_curve.png` dan catat untuk aplikasi.
3. Jika metrik test turun drastis di bawah valid, selidiki kemungkinan kebocoran data pada valid atau pergeseran distribusi sebelum melakukan export.

## 10. Export Model

Pilih format export sesuai platform target:

| Target | Format | Perintah |
| :--- | :--- | :--- |
| Server, web, umum (default) | ONNX | `format="onnx"` |
| GPU NVIDIA | TensorRT | `format="engine"` (export pada GPU target yang sama) |
| Android, iOS, edge | LiteRT (`.tflite`) | `format="litert"` (nama lama `tflite` sudah usang) |
| CPU Intel | OpenVINO | `format="openvino"` |
| Raspberry Pi | NCNN | `format="ncnn"` |

Export utama ke ONNX:

```python
onnx_path = final.export(format="onnx", imgsz=<IMGSZ_PEMENANG>, simplify=True)
print(onnx_path)
```

Untuk target lain, ulangi proses export dengan `format` yang sesuai lalu validasi ulang akurasinya.

## 10b. Jalur Mobile (Android)

**Kandidat model:** `yolo26n` (paling ringan) dan `yolo26s`. Pilih model terkecil yang memenuhi target akurasi dan kecepatan inferensi di perangkat uji.

**Format:** gunakan `format="litert"` untuk menghasilkan satu berkas `.tflite`.

```python
# FP32: akurasi paling aman
final.export(format="litert", imgsz=<IMGSZ_PEMENANG>)

# Bobot INT8, aktivasi FP32: file lebih kecil, tidak butuh data kalibrasi (coba ini dulu)
final.export(format="litert", imgsz=<IMGSZ_PEMENANG>, quantize="w8a32")

# INT8 penuh: butuh data kalibrasi, validasi akurasinya ekstra hati-hati
final.export(format="litert", imgsz=<IMGSZ_PEMENANG>, quantize=8, data=DATA)
```

Ketentuan integrasi berkas hasil export pada aplikasi Android:

* Proses export LiteRT selalu berjalan di CPU.
* Input model bertipe `float32`, RGB, channels first `(1, 3, H, W)`, dengan skala `0` sampai `1` tanpa pengurangan mean atau standar deviasi.
* YOLO26 bersifat tanpa NMS (`end2end`). Bentuk output deteksi default adalah `(1, 300, 6)` yang berisi 4 koordinat kotak, skor, dan ID kelas dalam satuan piksel input. Selalu cetak shape output dari berkas hasil export untuk memastikan kontrak tensor.
* Daftar nama kelas, jenis tugas, dan `imgsz` sudah tertanam di metadata berkas `.tflite`.

**Validasi LiteRT:**

```python
tl = YOLO("<path_file>.tflite")
mt = tl.val(data=DATA, split="test", imgsz=<IMGSZ_PEMENANG>)
print("LiteRT mAP50:", mt.box.map50, "| mAP50-95:", mt.box.map)
```

Bandingkan hasilnya terhadap `.pt`. Jika kuantisasi `int8` penuh turun lebih dari sekitar 1 poin, gunakan varian `w8a32` atau FP32.

**Integrasi ke aplikasi:**

* Jalur tercepat menggunakan plugin Flutter resmi Ultralytics YOLO yang menjalankan `.tflite` langsung di Android dengan dukungan kamera langsung.
* Jalur alternatif native memakai LiteRT Interpreter dengan pra pemrosesan letterbox RGB `0` sampai `1` serta parsing output manual.

**Uji pada ponsel target (wajib):**

* Ukur FPS dan latensi pada ponsel target dengan spesifikasi terendah.
* Pastikan perangkat tidak cepat panas saat pemindaian kamera berlangsung terus menerus.
* Uji dengan foto daun langsung dari kamera ponsel pada bermacam kondisi cahaya di luar dataset.

## 11. Validasi Hasil Export (Wajib)

Model export yang belum divalidasi tidak dianggap selesai.

```python
onx = YOLO(onnx_path)
mo = onx.val(data=DATA, split="test", imgsz=<IMGSZ_PEMENANG>)
print("ONNX mAP50:", mo.box.map50, "| mAP50-95:", mo.box.map)
print("kecepatan (ms):", mo.speed)
```

Kriteria kelulusan:

* Selisih `mAP50:95` atau `mAP50` antara `.pt` dan export berada dalam batas aman (`< 0.03` poin untuk LiteRT `w8a32`).
* Pengujian inferensi pada 5 sampai 10 gambar nyata termasuk foto kebun menunjukkan kesesuaian visual antara `.pt` dan hasil export.
* Kecepatan inferensi dicatat sebagai acuan.

## 12. Artefak Akhir

Struktur artefak hasil pelatihan disimpan rapi pada direktori rilis model:

```text
final/
  best.pt
  best.onnx
  best.tflite            # versi LiteRT untuk Android (kalau dipakai)
  data.yaml              # daftar kelas
  results.csv
  confusion_matrix_normalized.png
  F1_curve.png
  experiments.md         # tabel eksperimen bagian 8
  README.md              # catatan model
```

Catatan minimal `README.md` artefak memuat nama dan versi model, `imgsz`, daftar urutan kelas, detail pra pemrosesan letterbox RGB `0` sampai `1`, ambang confidence terpilih, metrik valid dan test beserta kelas terlemah, serta versi dataset dan versi `ultralytics`.

```python
import shutil
os.makedirs("/content/drive/MyDrive/tomato_yolo/final", exist_ok=True)
shutil.copy(f"{PROJECT}/<NAMA_RUN_PEMENANG>/weights/best.pt",
            "/content/drive/MyDrive/tomato_yolo/final/best.pt")
shutil.copy(onnx_path, "/content/drive/MyDrive/tomato_yolo/final/best.onnx")
```

## 13. Pemecahan Masalah

| Masalah | Solusi |
| :--- | :--- |
| Dataset tidak ditemukan / path salah | Buka `data.yaml`, ubah `train`, `val`, dan `test` menjadi path absolut misalnya `/content/dataset/train/images` |
| CUDA kehabisan memori | Turunkan `batch`, pakai ukuran model lebih kecil, atau turunkan `imgsz` |
| Runtime Colab terputus | Lanjutkan pelatihan dengan `resume=True` dari `last.pt` di Drive |
| RAM penuh akibat `cache=True` | Ubah menjadi `cache=False` |
| mAP valid tinggi tetapi test rendah | Periksa kebocoran data dan perbedaan distribusi antar split |
| Recall satu kelas sangat rendah | Tambah data kelas tersebut, audit label, atau naikkan `imgsz` |
| Hasil export jauh berbeda dari `.pt` | Pastikan `imgsz` dan pra pemrosesan identik, serta hindari `half` bila belum stabil |

## 14. Kriteria Selesai (Definition of Done)

* [x] Audit data selesai dan temuan dicatat
* [x] Baseline `E0` selesai, minimal 2 eksperimen pembanding dijalankan (`E1`, `E3`, `E4`)
* [x] Model pemenang dipilih lewat split valid (`E4_merged_n_640`)
* [x] Evaluasi split test dijalankan dan dicatat pada `retrain_summary.json`
* [x] Ambang confidence ditentukan (`0.513` puncak F1, serta ambang `0.35` dan `0.65` pada aplikasi)
* [x] Export ONNX berhasil dan divalidasi
* [x] Validasi paritas export lulus dengan selisih akurasi kecil (`0.0054` lebih rendah pada `mAP50`)
* [ ] Pengujian langsung di ponsel target Poco M5 selesai seluruhnya untuk milestone rilis aplikasi
* [x] Seluruh artefak tersimpan rapi beserta dokumentasi model
