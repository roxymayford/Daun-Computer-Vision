# Knowledge Distillation: YOLO26s → Student Backbone Ringan (`ml/kd/`)

Modul penelitian untuk menguji pemindahan pengetahuan (feature + dense logit distillation + adaptive embedding prototype) dari **YOLO26s** (teacher) ke detektor student FCOS berbackbone ringan (**GhostNet-1.0**, **MobileNetV3-Large**, **ResNet-18**, **ResNet-50**) pada dataset deteksi penyakit daun tomat (`17.936` gambar unik).

## Struktur Direktori

```text
ml/kd/
├─ config.yaml             # Konfigurasi pusat (seed, split, teacher, student, KD, Phase 6 & 7)
├─ ASSUMPTIONS.md          # Keputusan terkunci & batasan eksperimen
├─ REPORT.md               # Template laporan akhir (diisi murni dari results/*.csv)
├─ requirements.txt        # Dependensi Kaggle GPU
├─ splits/                 # Manifest split beku train/val/test (MD5 + path relatif)
├─ weights/                # Weight teacher & checkpoint student terbaik
├─ results/                # Keluaran CSV per eksperimen & seed, env.txt, summary_tables.md
├─ figures/                # Grafik PNG hasil Phase 5 & 6
├─ mobile/README.md        # Spesifikasi fitur HP (7.4) & protokol benchmark Poco M5 (7.5)
├─ src/
│  ├─ utils.py             # Seed, env dump, validator config, CSV & checkpoint helper
│  ├─ freeze_split.py      # Pembangun & pembeku split 4 dataset Kaggle (MD5 dedup)
│  ├─ data.py              # Dataset YOLO -> torchvision (+1 offset, empty-box guard)
│  ├─ teacher.py           # Wrapper YOLO26s/n (hooks model[-1].f + one2many logits)
│  ├─ student.py           # Backbone timm features_only (8/16/32) + FPN + FCOS
│  ├─ distill.py           # FeatureKD (1x1 adapter), DenseLogitKD (T), ObjectnessKD
│  ├─ train.py             # Loop training E1..E6 + AMP + early stopping + --smoke
│  ├─ evaluate.py          # Evaluator tunggal torchmetrics MAP + neg FPR + GFLOPs/latency
│  ├─ adapt.py             # Fase 6: real field_test + korupsi sintetis + few-shot
│  ├─ embed_head.py        # Fase 7: class-agnostic FCOS + 128-d prototype bank
│  ├─ export.py            # Export raw LiteRT (.tflite) tanpa NMS + cek paritas 50 gambar
│  └─ analyze.py           # Agregasi CSV, retention/ms, uji t/bootstrap, grafik
├─ kaggle/
│  ├─ kernel-metadata.json # Metadata Kaggle script (4 dataset_sources)
│  └─ run_kd.py            # Entrypoint 1-perintah per fase (--phase smoke,0..7)
└─ tests/
   └─ test_pure_logic.py   # Unit test pure-Python tanpa PyTorch (aman di RAM 2 GB)
```

## Validasi Aman di Mesin Lokal (Tanpa PyTorch / RAM 2 GB)

```bash
python3 -m compileall -q ml/kd/src ml/kd/kaggle ml/kd/tests
python3 -m unittest discover -s ml/kd/tests -v
```

## Perintah Satu Baris per Fase (Jalankan di Kaggle GPU T4)

Dari direktori `ml/kd/kaggle/` (atau dengan `PYTHONPATH=ml/kd`):

| Fase | Tujuan | Perintah |
|---|---|---|
| Smoke | Cek import, forward teacher+student (E4 & E6), dan export `.tflite` | `python kaggle/run_kd.py --phase smoke` |
| Fase 0 | Catat `results/env.txt` dan bekukan split `splits/{train,val,test}.txt` | `python kaggle/run_kd.py --phase 0` |
| Fase 1 | Latih teacher YOLO26s (resep E4) & cek paritas evaluator tunggal vs Ultralytics | `python kaggle/run_kd.py --phase 1` |
| Fase 2 | Visualisasi 10 sampel GT + tes batch melewati teacher & student | `python kaggle/run_kd.py --phase 2` |
| Fase 3 | Latih student baseline `E1` tanpa KD (per backbone & seed) | `python kaggle/run_kd.py --phase 3 --backbone ghostnet_100 --seed 0` |
| Fase 4 | Ablasi KD `E2`/`E3`/`E4` (tambah `--tune` untuk sweep λ/T 30 epoch) | `python kaggle/run_kd.py --phase 4 --exp E4 --backbone ghostnet_100 --seed 0` |
| Fase 5 | Tabel utama, retention/ms, paired bootstrap/t-test, & grafik `figures/` | `python kaggle/run_kd.py --phase 5` |
| Fase 6 | Domain shift (`field_test` + korupsi sintetis) zero-shot & few-shot | `python kaggle/run_kd.py --phase 6 --backbone ghostnet_100` |
| Fase 7 | Training `E6` base-only, eval novel `k={1,5,10}`, & export LiteRT + cek paritas | `python kaggle/run_kd.py --phase 7 --backbone ghostnet_100 --seed 0` |
