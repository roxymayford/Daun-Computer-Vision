# Model Data & Skema Penyimpanan: Tomasick

| Header | Isi |
| :--- | :--- |
| Tujuan | Skema database SQLite lokal, kebijakan penyimpanan gambar, format JSON aset, dan migrasi skema |
| Status | Final |
| Versi | 2.1 (9 Desember 2026) |
| Dokumen Terkait | [PRD](PRD.md), [Alur Pengguna](USER-FLOWS.md), [Arsitektur](ARCHITECTURE.md), [Integrasi ML](ML-INTEGRATION.md) |

## 1. Database Lokal (SQLite via Drift, berkas `tomasick.sqlite`)

### 1.1 Tabel `scans`

| Kolom | Tipe | Boleh Null | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER PK AUTOINCREMENT` | Tidak | Kunci utama internal |
| `uuid` | `TEXT UNIQUE` | Tidak | Pengenal unik UUID v4 yang juga menjadi nama berkas foto |
| `created_at` | `INTEGER` (epoch ms, UTC) | Tidak | Waktu pemindaian dibuat |
| `source` | `TEXT` | Tidak | Nilai `capture` atau `gallery` |
| `image_path` | `TEXT` | Tidak | Path relatif dari direktori dokumen aplikasi, misalnya `scans/2026/12/<uuid>.jpg` |
| `thumb_path` | `TEXT` | Tidak | Path thumbnail, misalnya `thumbs/<uuid>.jpg` |
| `image_bytes` | `INTEGER` | Tidak | Total ukuran foto dan thumbnail dalam byte (`FR18`) |
| `tier` | `TEXT` | Tidak | Nilai `confident` atau `uncertain` (`notDetected` tidak disimpan sesuai `FR16`) |
| `primary_class_id` | `TEXT` | Tidak | Label kelas utama, misalnya `early_blight` |
| `primary_score` | `REAL` | Tidak | Skor keyakinan pada rentang `0` sampai `1` |
| `candidates_json` | `TEXT` | Tidak | Array JSON maksimal 2 objek `{class_id, score}` |
| `model_version` | `TEXT` | Tidak | Versi model dari `app_config.json` |
| `is_corrected` | `INTEGER` (boolean) | Tidak | Nilai bawaan `0`, berubah menjadi `1` jika pengguna mengirim koreksi |
| `handled_at` | `INTEGER` (epoch ms, UTC) | Ya | Kolom v2 untuk mencatat waktu penanganan scan berisiko tinggi (`NULL` berarti belum) |
| `location_id` | `INTEGER FK` ke `locations.id` (`ON DELETE SET NULL`) | Ya | Kolom v2 untuk menandai bedeng atau lokasi kebun opsional |

Indeks tabel: `idx_scans_created_at (created_at DESC)`, `idx_scans_primary_class (primary_class_id)`, dan `idx_scans_location (location_id)`.

> Catatan desain: nilai tingkat keparahan (`severity`) tidak diduplikasi di SQLite, melainkan diturunkan saat runtime dari `primary_class_id` melalui `assets/data/diseases.json`.

### 1.2 Tabel `detections`

| Kolom | Tipe | Boleh Null | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER PK` | Tidak | Kunci utama baris deteksi |
| `scan_id` | `INTEGER FK` ke `scans.id` (`ON DELETE CASCADE`) | Tidak | Referensi ke entri pemindaian induk |
| `class_id` | `TEXT` | Tidak | Label kelas yang terdeteksi |
| `score` | `REAL` | Tidak | Skor keyakinan kotak deteksi |
| `x1`, `y1`, `x2`, `y2` | `REAL` | Tidak | Koordinat kotak ternormalisasi pada rentang `0` sampai `1` relatif terhadap foto tersimpan |

Indeks tabel: `idx_detections_scan (scan_id)`.

### 1.3 Tabel `feedback`

| Kolom | Tipe | Boleh Null | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER PK` | Tidak | Kunci utama koreksi |
| `scan_id` | `INTEGER FK` ke `scans.id` (`ON DELETE CASCADE`, `UNIQUE`) | Tidak | Maksimal satu catatan koreksi tiap pemindaian (pengubahan bersifat pembaruan baris) |
| `created_at` | `INTEGER` (epoch ms) | Tidak | Waktu koreksi dicatat |
| `correct_label` | `TEXT` | Tidak | Salah satu dari 10 label kanonik, `not_tomato`, atau `unknown` |
| `note` | `TEXT` | Ya | Catatan tambahan pengguna maksimal 500 karakter |
| `exported_at` | `INTEGER` | Ya | Waktu terakhir kali baris ikut diekspor |

### 1.4 Tabel `locations` (Skema v2)

| Kolom | Tipe | Boleh Null | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER PK AUTOINCREMENT` | Tidak | Kunci utama lokasi |
| `name` | `TEXT UNIQUE` | Tidak | Nama lokasi `1` sampai `40` karakter, misalnya `Bedeng A` atau `Pot 1` |
| `created_at` | `INTEGER` (epoch ms, UTC) | Tidak | Waktu pembuatan lokasi |

### 1.5 Tabel `reminders` (Skema v2)

| Kolom | Tipe | Boleh Null | Keterangan |
| :--- | :--- | :--- | :--- |
| `id` | `INTEGER PK AUTOINCREMENT` | Tidak | Kunci utama jadwal pengingat |
| `scan_id` | `INTEGER FK` ke `scans.id` (`ON DELETE CASCADE`) | Tidak | Referensi pemindaian yang dijadwalkan untuk diperiksa ulang |
| `fire_at` | `INTEGER` (epoch ms, UTC) | Tidak | Jadwal notifikasi lokal |
| `done` | `INTEGER` (boolean) | Tidak | Nilai bawaan `0`, berubah `1` bila sudah selesai, dibatalkan, atau scan sudah ditangani |

Indeks tabel: `idx_reminders_fire_at (fire_at)`.

### 1.6 Preferensi Aplikasi (`shared_preferences`)

* `onboarding_done` (`bool`)
* `weather_location_mode` (`"auto"` atau `"manual"`)
* `weather_location_lat` (`double`) dan `weather_location_lon` (`double`) yang dibulatkan 2 desimal (`~1 km`)
* `weather_location_name` (`String`) sebagai label kota pilihan atau lokasi saat ini
* `weather_cache_payload` (`String` JSON) dan `weather_cache_fetched_at` (`int` epoch ms UTC)

### 1.7 Format `assets/data/tips.json`

Berisi daftar tips harian offline untuk bagian Tips hari ini (`FR28`) dalam bentuk array JSON berisi field `id`, `category` (`"photo"` atau `"care"`), dan `text`. Pemilihan tips memakai indeks `dayOfYear` zona waktu perangkat agar tetap konsisten sepanjang hari.

## 2. Penyimpanan Berkas Gambar

| Komponen | Aturan Penyimpanan |
| :--- | :--- |
| Direktori internal | `getApplicationDocumentsDirectory()/scans/` dan `/thumbs/` (privat aplikasi, sesuai `NFR09`) |
| Foto utama | Sisi terpanjang maksimal `1280 px`, format JPEG kualitas `85`, metadata EXIF dihapus setelah orientasi diperbaiki |
| Thumbnail | Sisi terpanjang `256 px`, format JPEG kualitas `80` |
| Penamaan berkas | Memakai UUID v4 |
| Penghapusan data | Menghapus baris di SQLite sekaligus menghapus berkas foto dan thumbnail dalam satu transaksi repository |
| Pembersihan berkas yatim | Saat aplikasi dimulai, berkas tanpa pasangan baris di tabel `scans` otomatis dibersihkan |

## 3. Retensi Data

* Tidak ada penghapusan otomatis berdasarkan usia data. Pengguna dapat memantau total ukuran penyimpanan lokal (penjumlahan `image_bytes`) dan menghapus entri satuan maupun seluruh riwayat (`FR18`).
* Hapus semua akan membersihkan seluruh baris `scans` (berantai ke `detections`, `feedback`, `reminders`) serta mengosongkan direktori `scans/`, `thumbs/`, dan `exports/`.

## 4. Format `assets/data/diseases.json`

```json
{
  "schema_version": 1,
  "content_version": "2026-12-05",
  "diseases": [
    {
      "class_id": "early_blight",
      "name_id": "Bercak kering",
      "name_common": "Early blight",
      "pathogen": "Alternaria solani (jamur)",
      "severity": "sedang",
      "symptoms": ["..."],
      "cause": "...",
      "treatment": ["..."],
      "prevention": ["..."],
      "see_expert_when": "...",
      "sources": [{"title": "...", "url": "..."}],
      "expert_verified": false
    }
  ]
}
```

| Field | Aturan Validasi |
| :--- | :--- |
| `class_id` | Wajib identik urutan dan ejaannya dengan `labels.txt` |
| `severity` | Salah satu dari `rendah`, `sedang`, `tinggi`, atau `tidak_ada` (khusus kelas `healthy`) |
| `treatment` | Rekomendasi kimia hanya boleh mencantumkan nama bahan aktif umum tanpa merek atau dosis |
| `sources` | Wajib memiliki minimal 1 sumber rujukan valid |
| `expert_verified` | Bernilai `false` karena materi dirangkum mandiri oleh penulis dari rujukan publik |

Sumber materi tiap entri berasal dari [Basis Pengetahuan Penyakit](DISEASE-KNOWLEDGE.md).

## 5. Format Ekspor Koreksi (ZIP)

Berkas diberi nama `tomasick-feedback-<yyyyMMdd-HHmmss>.zip`, dibuat di direktori `exports/` pada background isolate lalu dibagikan via share sheet sistem Android.

```text
feedback.json
images/<uuid>.jpg
```

```json
{
  "format_version": 1,
  "exported_at": "2026-12-05T10:00:00+07:00",
  "app_version": "1.2.1",
  "items": [
    {
      "scan_uuid": "...",
      "created_at": "2026-12-05T09:30:00+07:00",
      "image": "images/<uuid>.jpg",
      "model_version": "yolo26n-E4_merged_640-e2e-w8a32-2026-12-05",
      "predicted": {"class_id": "early_blight", "score": 0.52, "tier": "uncertain"},
      "detections": [{"class_id": "early_blight", "score": 0.52, "box_xyxy_norm": [0.1, 0.2, 0.6, 0.8]}],
      "correct_label": "septoria_spot",
      "note": "..."
    }
  ]
}
```

Bundel ZIP hanya mencakup entri yang sudah diberi koreksi tanpa menyertakan identitas pengguna maupun koordinat lokasi. Koordinat `box_xyxy_norm` disediakan agar mudah dikonversi kembali ke format anotasi YOLO saat pelatihan ulang model.

## 6. Migrasi Skema Database

* Versi skema Drift dimulai dari `1` lalu ditingkatkan menjadi **`2`** (penambahan tabel `locations`, tabel `reminders`, serta kolom `scans.handled_at` dan `scans.location_id`). Setiap perubahan struktur wajib menaikkan `schemaVersion` dan melengkapi `MigrationStrategy.onUpgrade` dengan `stepByStep`.
* Snapshot skema disimpan pada `drift_schemas/` (`drift_schema_v1.json` dan `drift_schema_v2.json`) dan diverifikasi lewat pengujian migrasi otomatis (`TC33`).
* `diseases.json` memiliki penanda `schema_version`; parser akan menolak versi yang tidak dikenal pada tahap pengujian unit.
