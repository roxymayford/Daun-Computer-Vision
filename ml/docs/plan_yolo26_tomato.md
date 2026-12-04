# Plan: Deteksi Penyakit Daun Tomat dengan YOLO26 (Data sampai Export)

Dataset: Roboflow `tomato-leaf-diseases-0n4pp / tomato-n9beu`, version 4
Compute: Google Colab, GPU T4
Output akhir: `best.pt` + model export (ONNX, plus format lain sesuai target deploy) yang sudah divalidasi

---

## 0. Keputusan yang sudah dikunci

| Hal | Keputusan | Alasan singkat |
|---|---|---|
| Task | Object detection | Dataset punya bounding box |
| Model | Ultralytics **YOLO26**, pretrained COCO | Pipeline train sampai export paling mulus |
| Checkpoint awal | `yolo26s.pt` | Seimbang kecepatan dan akurasi, naik ke `m` kalau perlu |
| Format dataset | `yolov8` (txt + `data.yaml`) | Dibaca langsung oleh Ultralytics, tidak perlu konversi dari VOC |
| Resolusi awal | 640 | Naik ke 800 atau 960 kalau lesion kecil |
| Alternatif pembanding | RF-DETR Small (opsional, format `coco`) | Lisensi Apache 2.0, kuat di domain baru |
| Metrik utama | mAP50-95, lalu mAP50 dan recall per kelas | mAP50-95 lebih ketat ke kualitas bbox |
| Target deploy | App Android (format LiteRT `.tflite`) | Kandidat model: `yolo26n` dan `yolo26s`, lihat bagian 10b |

Catatan lisensi: YOLO26 memakai AGPL-3.0. Untuk tugas/kuliah ini tidak jadi masalah. Kalau suatu saat dirilis komersial, cek lisensi Ultralytics atau pertimbangkan RF-DETR (Apache 2.0 untuk ukuran Nano sampai Large).

---

## 1. Aturan eksekusi (penting kalau dijalankan oleh agent)

1. Jangan tanya balik. Ambil keputusan sendiri, tulis asumsi di akhir.
2. API key hanya dari Colab Secrets (`userdata.get`), jangan pernah hardcode atau ditulis ke file.
3. Split **test hanya dipakai sekali**, di tahap evaluasi final. Semua keputusan tuning pakai split `valid`.
4. Semua eksperimen dicatat di tabel (bagian 8).
5. Semua output penting disimpan ke Google Drive tiap tahap selesai.
6. Semua langkah ditulis sebagai script/cell yang bisa dijalankan ulang dari atas.

---

## 2. Setup Colab

1. `Runtime > Change runtime type > T4 GPU`
2. Tambah secret `ROBOFLOW_API_KEY` di sidebar kiri (ikon kunci) dan nyalakan **Notebook access**.

```python
!nvidia-smi
!pip install -q "ultralytics[export-litert]" roboflow   # extra export-litert dipasang di awal supaya export ke Android tidak bentrok dengan PyTorch

from google.colab import drive, userdata
drive.mount("/content/drive")

PROJECT = "/content/drive/MyDrive/tomato_yolo/runs"   # checkpoint tersimpan di Drive
import os; os.makedirs(PROJECT, exist_ok=True)
```

Dataset disimpan di disk lokal `/content` (cepat), sedangkan hasil training ke Drive (tahan kalau runtime putus).

---

## 3. Download dataset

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

Kalau nanti Ultralytics bilang dataset tidak ketemu, ubah path di `data.yaml` jadi absolut (lihat bagian 13).

---

## 4. Audit data (jangan lewati)

Tujuan: tahu masalah data sebelum buang waktu GPU.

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

Yang dicek dan tindakannya:

| Temuan | Tindakan |
|---|---|
| Kelas dengan instance sangat sedikit | Catat sebagai risiko, jangan kaget kalau recall kelas itu rendah. Tambah data kalau bisa |
| Imbalance berat antar kelas | Lihat per-kelas di evaluasi, jangan percaya angka rata-rata saja |
| Gambar dengan label kosong terlalu banyak | Cek apakah memang gambar background atau label hilang |
| Gambar yang sama muncul di train dan valid/test | Kalau ada, bersihkan. Ini bikin metrik terlalu bagus (leakage) |
| Bbox salah/geser | Cek visual 20 sampel acak per kelas |

Visual cek cepat:

```python
from ultralytics.utils.plotting import plot_labels  # atau buka labels.jpg dari folder hasil train
```

Setelah training pertama, `labels.jpg` dan `train_batch*.jpg` di folder run juga menunjukkan distribusi dan contoh augmentasi.

---

## 5. Baseline training (E0)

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

Kalau runtime putus di tengah jalan:

```python
YOLO(f"{PROJECT}/E0_s_640/weights/last.pt").train(resume=True)
```

---

## 6. Evaluasi dan error analysis

Pakai split **valid** untuk keputusan:

```python
best = YOLO(f"{PROJECT}/E0_s_640/weights/best.pt")
m = best.val(data=DATA, split="val", imgsz=640)
print("mAP50:", m.box.map50, "| mAP50-95:", m.box.map)
for i, v in enumerate(m.box.maps):
    print(names[i], round(float(v), 3))
```

Yang dilihat di folder hasil run:

- `results.csv` dan `results.png`: loss dan mAP per epoch. Kalau loss train turun tapi mAP valid stagnan atau turun, itu overfitting.
- `confusion_matrix_normalized.png`: penyakit mana yang sering tertukar.
- `PR_curve.png`, `F1_curve.png`: kualitas per kelas dan threshold confidence terbaik.
- Prediksi di gambar valid yang salah: apakah miss (recall), salah kelas, atau bbox longgar.

Hasil analisis menentukan langkah iterasi di bagian 7.

---

## 7. Iterasi (urutan prioritas, ubah satu hal per eksperimen)

Urutan ini dari yang biasanya paling berdampak per usaha:

1. **Perbaiki data** (label salah, leakage, kelas langka). Biasanya lebih berpengaruh dari ganti model.
2. **Resolusi**: kalau lesion kecil atau recall rendah, coba `imgsz=800` lalu `960`.
3. **Ukuran model**: bandingkan `yolo26s` dengan `yolo26m`.
4. **Augmentasi** sesuai kondisi lapangan: variasi brightness (`hsv_v`), rotasi/flip, blur. Naikkan kalau foto training polos tapi foto deploy berantakan.
5. **Epochs dan patience**: kalau kurva mAP masih naik di akhir, tambah epochs.
6. **Pembanding RF-DETR** (opsional): `pip install rfdetr`, download dataset format `coco`, train ukuran Small. Bandingkan di split valid yang sama.

Contoh eksperimen:

```python
for name, weights, sz in [("E1_s_800", "yolo26s.pt", 800),
                          ("E2_m_640", "yolo26m.pt", 640),
                          ("E3_n_640", "yolo26n.pt", 640)]:
    YOLO(weights).train(data=DATA, epochs=100, imgsz=sz, batch=16,
                        patience=20, seed=0, project=PROJECT, name=name)
```

Kalau OOM di T4: turunkan `batch` ke 8 (atau `batch=-1` untuk auto).

---

## 8. Tabel eksperimen (isi sambil jalan)

| ID | Model | imgsz | Perubahan | mAP50 (val) | mAP50-95 (val) | Kelas terlemah | Catatan |
|---|---|---|---|---|---|---|---|
| E0 | yolo26s | 640 | baseline | | | | |
| E1 | yolo26s | 800 | resolusi naik | | | | |
| E2 | yolo26m | 640 | model lebih besar | | | | |
| E3 | yolo26n | 640 | kandidat mobile | | | | |

**Aturan memilih pemenang:** ambil model **terkecil** yang selisih mAP50-95-nya dalam kisaran 1 poin dari yang terbaik. Model kecil lebih ringan di export dan inference. Untuk target Android, kecepatan di HP asli (bagian 10b) ikut jadi pertimbangan, tidak cuma mAP.

---

## 9. Model final dan threshold

1. Evaluasi pemenang di split **test** (sekali saja):

```python
final = YOLO(f"{PROJECT}/<NAMA_RUN_PEMENANG>/weights/best.pt")
mt = final.val(data=DATA, split="test", imgsz=<IMGSZ_PEMENANG>)
print("TEST mAP50:", mt.box.map50, "| mAP50-95:", mt.box.map)
```

2. Pilih threshold confidence dari `F1_curve.png` (puncak kurva F1). Catat nilainya untuk dipakai saat inference.
3. Kalau metrik test jauh di bawah valid, curigai leakage di valid atau split test beda distribusi. Selidiki dulu sebelum export.

---

## 10. Export

Pilih format sesuai target deploy:

| Target | Format | Perintah |
|---|---|---|
| Server/web/umum (default) | ONNX | `format="onnx"` |
| GPU NVIDIA | TensorRT | `format="engine"` (export di GPU yang sama dengan tempat deploy) |
| Android / iOS / edge | LiteRT (`.tflite`) | `format="litert"` (lihat 10b). Nama lama `tflite` sudah deprecated |
| CPU Intel | OpenVINO | `format="openvino"` |
| Raspberry Pi | NCNN | `format="ncnn"` |

Export utama (ONNX):

```python
onnx_path = final.export(format="onnx", imgsz=<IMGSZ_PEMENANG>, simplify=True)
print(onnx_path)
```

Opsional untuk target lain: ulangi dengan `format` berbeda. Untuk model yang mau dikecilkan di GPU bisa coba `half=True`, lalu validasi ulang karena akurasi bisa bergeser sedikit.

---

## 10b. Jalur mobile (Android)

**Kandidat model:** `yolo26n` (paling ringan) dan `yolo26s`. Pilih yang terkecil dengan akurasi dan kecepatan di HP yang masih cukup.

**Format:** `format="litert"`, hasilnya satu file `.tflite`. Nama lama `format="tflite"` sudah deprecated sejak Ultralytics 8.4.83 (hanya jadi alias ke `litert`).

```python
# FP32: akurasi paling aman
final.export(format="litert", imgsz=<IMGSZ_PEMENANG>)

# Bobot INT8, aktivasi FP32: file lebih kecil, tidak butuh data kalibrasi (coba ini dulu)
final.export(format="litert", imgsz=<IMGSZ_PEMENANG>, quantize="w8a32")

# INT8 penuh: butuh data kalibrasi, validasi akurasinya ekstra hati-hati
final.export(format="litert", imgsz=<IMGSZ_PEMENANG>, quantize=8, data=DATA)
```

Hal yang perlu diketahui saat memakai file hasil export di app:

- Export LiteRT selalu berjalan di CPU, jadi tidak perlu khawatir soal GPU saat export.
- Input model: RGB, channels-first `(1, 3, H, W)`, float32, skala 0 sampai 1 (tanpa normalisasi mean/std).
- YOLO26 itu NMS-free. Output deteksi default berbentuk `(1, 300, 6)`: tiap baris berisi 4 nilai box, skor, dan kelas, dengan koordinat dalam piksel input. Jadi app tidak perlu NMS. **Cetak shape output dari file hasil export untuk memastikan**, dan jangan menyalin mentah tutorial YOLOv8 yang memakai NMS.
- Nama kelas, task, dan `imgsz` tersimpan di metadata file `.tflite`.

**Validasi:**

```python
tl = YOLO("<path_file>.tflite")
mt = tl.val(data=DATA, split="test", imgsz=<IMGSZ_PEMENANG>)
print("LiteRT mAP50:", mt.box.map50, "| mAP50-95:", mt.box.map)
```

Bandingkan dengan `.pt`. Kalau INT8 penuh turun lebih dari sekitar 1 poin, pakai `w8a32` atau FP32.

**Integrasi ke app:**

- Paling cepat untuk tugas: plugin Flutter resmi Ultralytics YOLO, yang menjalankan `.tflite` hasil export di Android (kamera real-time dan akselerasi GPU).
- Kalau native Kotlin/Java: pakai LiteRT/TFLite Interpreter, lalu tulis sendiri preprocessing (resize/letterbox, RGB, skala 0 sampai 1) dan parsing output.

**Tes di HP asli (wajib):**

- Ukur latency/FPS di HP paling lemah yang jadi target.
- Cek HP tidak terlalu panas saat kamera jalan terus.
- Tes dengan foto daun dari kamera HP di berbagai kondisi cahaya, bukan cuma gambar dari dataset.

---

## 11. Validasi hasil export (wajib)

Export yang belum divalidasi belum dianggap selesai.

```python
onx = YOLO(onnx_path)
mo = onx.val(data=DATA, split="test", imgsz=<IMGSZ_PEMENANG>)
print("ONNX mAP50:", mo.box.map50, "| mAP50-95:", mo.box.map)
print("kecepatan (ms):", mo.speed)
```

Kriteria lolos:

- Selisih mAP50-95 antara `.pt` dan export kurang dari sekitar 1 poin. Kalau lebih, cek `imgsz`, preprocessing, atau opsi export (misal `half`).
- Tes inference pada 5 sampai 10 gambar nyata, termasuk satu atau dua foto dari kondisi lapangan, dan bandingkan hasil `.pt` vs export secara visual.
- Catat kecepatan inference sebagai referensi.

---

## 12. Artefak akhir

Simpan ke `Drive/tomato_yolo/final/`:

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
  README.md              # catatan di bawah
```

Isi `README.md` minimal:

- Nama dan versi model, `imgsz`, daftar kelas beserta urutannya
- Preprocessing yang dipakai (resize/letterbox ke `imgsz`, RGB, skala 0 sampai 1)
- Threshold confidence yang dipilih
- Metrik valid dan test, serta kelas terlemah
- Versi dataset (Roboflow v4) dan versi `ultralytics` yang dipakai (`pip show ultralytics`)

Salin hasil dari Colab:

```python
import shutil
os.makedirs("/content/drive/MyDrive/tomato_yolo/final", exist_ok=True)
shutil.copy(f"{PROJECT}/<NAMA_RUN_PEMENANG>/weights/best.pt",
            "/content/drive/MyDrive/tomato_yolo/final/best.pt")
shutil.copy(onnx_path, "/content/drive/MyDrive/tomato_yolo/final/best.onnx")
```

---

## 13. Troubleshooting

| Masalah | Solusi |
|---|---|
| Dataset not found / path salah | Buka `data.yaml`, ganti `train/val/test` jadi path absolut, misal `/content/dataset/train/images` |
| CUDA out of memory | Turunkan `batch`, atau pakai model lebih kecil, atau turunkan `imgsz` |
| Runtime Colab putus | Lanjutkan dengan `resume=True` dari `last.pt` di Drive |
| RAM penuh karena `cache=True` | Hapus `cache=True` |
| mAP valid bagus tapi test jelek | Cek leakage dan perbedaan distribusi antar split |
| Satu kelas recall-nya sangat rendah | Tambah data kelas itu, cek label, atau naikkan `imgsz` |
| Hasil export beda jauh dari `.pt` | Pastikan `imgsz` sama, samakan preprocessing, jangan pakai `half` dulu |

---

## 14. Definition of done

- [ ] Audit data selesai dan temuan dicatat
- [ ] Baseline E0 selesai, minimal 2 eksperimen pembanding
- [ ] Model pemenang dipilih lewat split valid
- [ ] Evaluasi test dijalankan sekali, hasil dicatat
- [ ] Threshold confidence ditentukan
- [ ] Export ONNX (dan format target lain kalau perlu) berhasil
- [ ] Export divalidasi: selisih akurasi kecil, tes gambar nyata lolos
- [ ] Untuk Android: export LiteRT berhasil, divalidasi, dan dites di HP asli
- [ ] Semua artefak tersimpan di Drive beserta README
