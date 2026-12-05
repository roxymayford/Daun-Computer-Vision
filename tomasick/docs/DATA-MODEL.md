# DATA-MODEL — tomasick

| Header | Isi |
|---|---|
| Tujuan | Skema DB lokal, penyimpanan file, format JSON, migrasi |
| Status | final |
| Versi | 2.0 (2026-12-05) |
| Dirujuk | `PRD.md`, `USER-FLOWS.md`, `ARCHITECTURE.md`, `ML-INTEGRATION.md` |

## 1. Database (SQLite via drift, file `tomasick.sqlite`)

### 1.1 `scans`

| Kolom | Tipe | Null | Keterangan |
|---|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | tidak | |
| `uuid` | TEXT UNIQUE | tidak | UUID v4, juga nama file foto |
| `created_at` | INTEGER (epoch ms, UTC) | tidak | |
| `source` | TEXT | tidak | `capture` \| `gallery` |
| `image_path` | TEXT | tidak | Relatif terhadap app documents dir, mis. `scans/2026/12/<uuid>.jpg` |
| `thumb_path` | TEXT | tidak | `thumbs/<uuid>.jpg` |
| `image_bytes` | INTEGER | tidak | Ukuran foto + thumbnail (untuk total penyimpanan, FR-18) |
| `tier` | TEXT | tidak | `confident` \| `uncertain` (notDetected tidak disimpan, FR-16) |
| `primary_class_id` | TEXT | tidak | label, mis. `early_blight` |
| `primary_score` | REAL | tidak | 0–1 |
| `candidates_json` | TEXT | tidak | JSON array ≤ 2 `{class_id, score}` |
| `model_version` | TEXT | tidak | dari `app_config.json` |
| `is_corrected` | INTEGER (bool) | tidak | default 0; 1 bila ada feedback |
| `handled_at` | INTEGER (epoch ms, UTC) | ya | **v2**, waktu user menandai scan `tinggi` sudah ditangani (`NULL` = belum) |
| `location_id` | INTEGER FK → `locations.id` ON DELETE SET NULL | ya | **v2**, tag lokasi/bedeng opsional |

Index: `idx_scans_created_at (created_at DESC)`, `idx_scans_primary_class (primary_class_id)`, `idx_scans_location (location_id)`.

> Catatan: `severity` tidak disimpan di SQLite; nilainya diturunkan saat runtime dari `primary_class_id` lewat `assets/data/diseases.json` agar tidak ada data ganda.

### 1.2 `detections`

| Kolom | Tipe | Null | Keterangan |
|---|---|---|---|
| `id` | INTEGER PK | tidak | |
| `scan_id` | INTEGER FK → `scans.id` ON DELETE CASCADE | tidak | |
| `class_id` | TEXT | tidak | |
| `score` | REAL | tidak | |
| `x1`,`y1`,`x2`,`y2` | REAL | tidak | Ternormalisasi 0–1 terhadap foto tersimpan |

Index: `idx_detections_scan (scan_id)`.

### 1.3 `feedback`

| Kolom | Tipe | Null | Keterangan |
|---|---|---|---|
| `id` | INTEGER PK | tidak | |
| `scan_id` | INTEGER FK → `scans.id` ON DELETE CASCADE, UNIQUE | tidak | Satu feedback per scan (edit = update) |
| `created_at` | INTEGER (epoch ms) | tidak | |
| `correct_label` | TEXT | tidak | salah satu 10 label \| `not_tomato` \| `unknown` |
| `note` | TEXT | ya | maks. 500 karakter |
| `exported_at` | INTEGER | ya | terakhir kali ikut ekspor |

### 1.4 `locations` (v2)

| Kolom | Tipe | Null | Keterangan |
|---|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | tidak | |
| `name` | TEXT UNIQUE | tidak | 1–40 karakter, mis. `Bedeng A`, `Pot 1` |
| `created_at` | INTEGER (epoch ms, UTC) | tidak | |

### 1.5 `reminders` (v2)

| Kolom | Tipe | Null | Keterangan |
|---|---|---|---|
| `id` | INTEGER PK AUTOINCREMENT | tidak | |
| `scan_id` | INTEGER FK → `scans.id` ON DELETE CASCADE | tidak | Scan yang perlu di-scan ulang |
| `fire_at` | INTEGER (epoch ms, UTC) | tidak | Jadwal notifikasi lokal |
| `done` | INTEGER (bool) | tidak | default 0; 1 bila sudah lewat, dibatalkan, atau scan ditangani |

Index: `idx_reminders_fire_at (fire_at)`.

### 1.6 Preferensi (bukan DB)

Disimpan di `shared_preferences`:

- `onboarding_done` (bool)
- `weather_location_mode` (`"auto"` \| `"manual"`)
- `weather_location_lat` (double), `weather_location_lon` (double) — dibulatkan 2 desimal (±1 km)
- `weather_location_name` (String) — nama kota manual atau label lokasi
- `weather_cache_payload` (String JSON), `weather_cache_fetched_at` (int epoch ms UTC)

### 1.7 Format `assets/data/tips.json`

Daftar tips harian offline untuk section "Tips hari ini" (`FR-28`): array objek `{ "id", "category": "photo" | "care", "text" }`. Dipilih berdasarkan `dayOfYear` zona waktu lokal agar stabil seharian.

## 2. Penyimpanan gambar

| Item | Aturan |
|---|---|
| Lokasi | `getApplicationDocumentsDirectory()/scans/` dan `/thumbs/` (internal, NFR-09) |
| Foto | Sisi panjang ≤ 1280 px, JPEG kualitas 85, EXIF dibuang (orientasi sudah diterapkan) |
| Thumbnail | Sisi panjang 256 px, JPEG 80 |
| Nama file | UUID v4 |
| Hapus | Hapus baris → hapus file foto + thumbnail (dalam satu operasi repository) |
| Konsistensi | Saat start, file yatim (tanpa baris) dihapus |

## 3. Retensi

- Tanpa batas otomatis. Pengguna melihat total ukuran (jumlah `image_bytes`) dan bisa hapus satu/semua (FR-18).
- Hapus semua = hapus semua baris `scans` (cascade) + kosongkan folder `scans/`, `thumbs/`, `exports/`.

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

| Field | Aturan |
|---|---|
| `class_id` | Wajib sama dengan `labels.txt` |
| `severity` | `rendah` \| `sedang` \| `tinggi` \| `tidak_ada` (untuk `healthy`) |
| `treatment` | Kimia hanya nama bahan aktif umum, tanpa merek/dosis |
| `sources` | Minimal 1 |
| `expert_verified` | `false` untuk versi tugas karena direview sendiri oleh penulis tanpa pakar agronomi |

Isi konten: `DISEASE-KNOWLEDGE.md` (sumber), JSON adalah turunannya.

## 5. Format ekspor feedback (ZIP)

Nama: `tomasick-feedback-<yyyyMMdd-HHmmss>.zip`, dibuat di `exports/` lalu dibagikan via share sheet.

```
feedback.json
images/<uuid>.jpg
```

```json
{
  "format_version": 1,
  "exported_at": "2026-12-05T10:00:00+07:00",
  "app_version": "1.0.0",
  "items": [
    {
      "scan_uuid": "…",
      "created_at": "2026-12-05T09:30:00+07:00",
      "image": "images/<uuid>.jpg",
      "model_version": "yolo26n-E3_n_640-e2e-w8a32-2026-12-04",
      "predicted": {"class_id": "early_blight", "score": 0.52, "tier": "uncertain"},
      "detections": [{"class_id": "early_blight", "score": 0.52, "box_xyxy_norm": [0.1, 0.2, 0.6, 0.8]}],
      "correct_label": "septoria_spot",
      "note": "…"
    }
  ]
}
```

Isi ZIP hanya scan yang punya feedback. Tidak ada data identitas/lokasi. `box_xyxy_norm` memudahkan konversi ke label YOLO untuk retrain.

## 6. Migrasi skema

- drift `schemaVersion` dimulai dari 1 (`M4`) lalu naik ke **2** (`M6`: tabel `locations`, `reminders`, kolom `scans.handled_at` dan `scans.location_id`). Setiap perubahan → naikkan versi + `MigrationStrategy.onUpgrade` dengan `stepByStep`.
- Simpan snapshot skema (`drift_dev schema dump`) di `drift_schemas/` (`drift_schema_v1.json`, `drift_schema_v2.json`) dan uji migrasi dengan `drift_dev schema generate` + `migration_test.dart` (`TC-33`).
- `diseases.json` diberi `schema_version`; parser menolak versi yang tidak dikenal (gagal di test, bukan di runtime).
