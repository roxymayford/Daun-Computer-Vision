# findings-modul.md: Hasil Uji Module Probe di POCO M5

> **Status:** Menunggu eksekusi skenario tes Langkah 5 di POCO M5 (`22071219CG`). Isi bagian yang bertanda `[...]` setelah mengetuk **4. Salin log** di aplikasi **Module Probe**.

## Ringkasan

[1–3 kalimat ringkasan hasil: apakah modul `vision.barcode` dan `mlkit.barcode.ui` berhasil dipasang lewat `ModuleInstall`, apakah Google Code Scanner berhasil membaca QR, serta dampaknya terhadap myBCA dan GoPay.]

## Info Awal Perangkat (dari Log Startup)

| Parameter | Nilai dari Log |
|---|---|
| Perangkat & Android | `[contoh: Xiaomi 22071219CG (stone), Android 14 (SDK 34)]` |
| Versi Google Play Services (`com.google.android.gms`) | `[versionName (versionCode)]` |
| Versi Play Store (`com.android.vending`) | `[versionName (versionCode)]` |
| Sisa Storage `/data` | `[bebas ... MB dari ... MB (...% terpakai)]` |
| RAM Bebas Awal | `[... MB dari ... MB, lowMemory=...]` |

## Tabel Hasil Skenario Tes (Langkah 5)

| Langkah | Aksi | Status / Output | `errorCode` / `status` | RAM Bebas |
|---|---|---|---|---|
| 1 | Buka Module Probe (startup) | `[...]` | `-` | `[... MB]` |
| 2 | Tekan `1. Cek status modul` (awal) | `barcode=[...], barcode_ui=[...], gabungan=[...]` | `[...]` | `[... MB]` |
| 3 | Tekan `2. Pasang modul barcode` | `alreadyInstalled=[...], status akhir=[...]` | `[...]` | `[... MB]` |
| 4 | Tekan `4. Salin log` | `[Tersalin]` | `-` | `-` |
| 5a | Tekan `1. Cek status modul` (setelah pasang) | `barcode=[...], barcode_ui=[...], gabungan=[...]` | `[...]` | `[... MB]` |
| 5b | Tekan `3. Tes Code Scanner Google` | `[Berhasil (panjang=...) / Gagal / Batal]` | `[...]` | `[... MB]` |
| 6a | Uji `myBCA → QRIS` (live & galeri) | `[Berhasil / Gagal ...]` | `-` | `-` |
| 6b | Uji `GoPay → QRIS` (live & galeri) | `[Berhasil / Gagal ...]` | `-` | `-` |

## Lampiran Log Mentah (`4. Salin log`)

```text
[Tempel seluruh output dari tombol "4. Salin log" di sini — pastikan tidak ada isi QR pribadi jika ada data sensitif]
```

## Kesimpulan & Draf Laporan

- **Kesimpulan teknis:** `[Isi setelah tes selesai berdasarkan tabel Langkah 6 di README.md]`
- **Draf laporan (bila perlu diajukan ke GoPay / BCA / Google ML Kit, tanpa data pribadi):**
  - *Perangkat:* POCO M5 (`22071219CG`), HyperOS 1.0 / Android 14
  - *GMS / Play Store:* `[isi dari log]`
  - *API & Error:* `ModuleInstallClient.installModules` / `GmsBarcodeScanner` → `[status & errorCode dari log]`
