# Module Probe (`id.local.moduleprobe`)

Aplikasi diagnostik Android satu layar (Kotlin + Jetpack Compose) untuk mengecek status ketersediaan modul dinamis Google ML Kit Barcode (`vision.barcode` dan `mlkit.barcode.ui`), memicu pemasangannya langsung lewat Google Play Services `ModuleInstall`, mencatat status + `errorCode` + RAM secara real-time, serta menguji pembacaan QR lewat Google Code Scanner.

## Versi Toolchain & Library

| Komponen | Versi Terpasang |
|---|---|
| Gradle Wrapper | `9.5.0` |
| Android Gradle Plugin (AGP) | `9.3.1` *(built-in Kotlin `2.2.10`)* |
| Kotlin Compose Compiler Plugin | `2.2.10` |
| `compileSdk` / `minSdk` / `targetSdk` | `37` / `24` / `34` |
| `androidx.compose:compose-bom` | `2026.12.00` |
| `androidx.core:core-ktx` | `1.19.1` |
| `androidx.lifecycle:lifecycle-runtime-ktx` | `2.11.1` |
| `androidx.activity:activity-compose` | `1.13.0` |
| `com.google.android.gms:play-services-mlkit-barcode-scanning` | `18.3.1` |
| `com.google.android.gms:play-services-code-scanner` | `16.1.0` |
| `com.google.android.gms:play-services-base` | `18.11.1` |

## Perubahan & Peningkatan dari Plan Dasar

1. **AGP 9.3.1 Built-in Kotlin:** Tidak menerapkan plugin `org.jetbrains.kotlin.android` karena AGP 9+ sudah menyertakan dukungan Kotlin bawaan (`android.builtInKotlin` default `true`); Compose memakai plugin resmi `org.jetbrains.kotlin.plugin.compose` versi `2.2.10`.
2. **Pengecekan per-modul + gabungan pada tombol 1:** Memanggil `areModulesAvailable` untuk `barcode` (`BarcodeScanner`), `barcode_ui` (`GmsBarcodeScanner`), dan `gabungan` keduanya, sekaligus mencetak `AvailabilityStatus` (`ALREADY_AVAILABLE(0)`, `READY_TO_DOWNLOAD(1)`, `UNKNOWN_MODULE(2)`).
3. **Dekode `ModuleInstallStatusCodes`:** Error non-nol pada `InstallStatusListener` dan `ApiException` didekode dengan `ModuleInstallStatusCodes.getStatusCodeString(...)` (mencakup kode `46000`–`46004` seperti `MODULE_NOT_FOUND`, `INSUFFICIENT_STORAGE`, dan `METERED_NETWORK_NOT_ALLOWED`).
4. **Info lingkungan tambahan (tanpa izin ekstra):** Mencatat `versionName` + `versionCode` untuk `com.google.android.gms` dan `com.android.vending` (lewat `<queries>`), sisa ruang `/data` (`StatFs`), dan status RAM (`ActivityManager.MemoryInfo`).
5. **Pengaman UX saat tes 5 menit:** Memasang `WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON` agar layar POCO M5 tidak mati selama menunggu pemasangan modul, menonaktifkan tombol 2 selama sesi instalasi masih aktif agar tidak tertekan ganda, dan auto-scroll log terbaru.
6. **Privasi QR:** Tombol 3 (`Test Code Scanner Google`) hanya mencatat panjang karakter (`b.rawValue?.length ?: 0`) dan tidak pernah mencatat isi QR ke layar maupun `Logcat`.

## Catatan Izin (`AndroidManifest.xml`)

- `ModuleProbe/app/src/main/AndroidManifest.xml` **tidak mendeklarasikan** `<uses-permission>` apa pun (baik `CAMERA` maupun `INTERNET`).
- Google Code Scanner berjalan di sisi Google Play Services sehingga **tidak memerlukan** izin `CAMERA` di APK ini (CI memverifikasi tidak ada `android.permission.CAMERA` di APK hasil build).
- Secara transitif, library `play-services-mlkit-barcode-scanning:18.3.1` dan `play-services-code-scanner:16.1.0` membawa `com.google.android.datatransport:transport-backend-cct:2.3.3` yang mendeklarasikan `INTERNET` dan `ACCESS_NETWORK_STATE` di manifest AAR-nya. Izin transitif tersebut sengaja tidak dihapus dengan `tools:node="remove"` agar komponen transport ML Kit tidak melempar `SecurityException`.

## Cara Build & Membuka di Android Studio

### Opsi 1: Android Studio (Laptop/PC)
1. Buka folder `ModuleProbe/` lewat **File → Open...** di Android Studio terbaru (yang mendukung AGP 9.3+ dan JDK 17/21).
2. Tunggu Gradle sync selesai (Android Studio akan mengunduh Gradle `9.5.0` dan dependensi Maven Google).
3. Klik **Build → Build Bundle(s) / APK(s) → Build APK(s)** atau jalankan di terminal:
   ```bash
   cd ModuleProbe
   ./gradlew assembleDebug
   ```
   Hasil APK berada di `ModuleProbe/app/build/outputs/apk/debug/app-debug.apk`.

### Opsi 2: GitHub Actions CI
Workflow `.github/workflows/build-module-probe.yml` otomatis membangun `module-probe-debug.apk` di branch `diag/module-probe`, memeriksa metadata & izin APK dengan `aapt2`, lalu mengunggah artefak `module-probe-debug-apk`.

## Cara Pasang di POCO M5

- **Cara paling aman (tanpa USB debugging):** Salin `module-probe-debug.apk` ke penyimpanan HP, ketuk file APK dari File Manager, izinkan *Install unknown apps* sementara untuk File Manager tersebut, lalu pasang. Setelah terpasang, matikan lagi izin *Install unknown apps*.
- **Via ADB:**
  ```bash
  adb install -r module-probe-debug.apk
  ```
  Setelah selesai, langsung matikan kembali **USB debugging** dan **Opsi pengembang** di HP agar tidak memicu blokir aplikasi perbankan (MyBCA).

## Skenario Tes di POCO M5 (Langkah 5)

Persiapan: sambungkan ke **Wi-Fi**, baterai di atas 50%, **restart HP**, dan **jangan buka aplikasi lain**.

1. Buka **Module Probe**. Catat tiga baris pertama (perangkat, versi GMS + Play Store, storage `/data`, dan RAM bebas).
2. Tekan **1. Cek status modul**. Catat hasil `barcode`, `barcode_ui`, dan `gabungan`.
3. Tekan **2. Pasang modul barcode** **sekali saja**. Biarkan **Module Probe** tampil di layar tanpa berpindah aplikasi sampai status `COMPLETED`, `FAILED`, atau `CANCELED` (maksimal 5 menit).
4. Tekan **4. Salin log** lalu simpan hasilnya ke catatan atau tempel ke `findings-modul.md`.
5. Tekan **1. Cek status modul** lagi. Jika `true`, tekan **3. Tes Code Scanner Google** dan scan QRIS merchant atau QR non-pribadi.
6. Buka **myBCA → QRIS** (diamkan sejenak, lalu tes scan langsung dan upload dari galeri), lalu lanjut tes **GoPay**.

## Panduan Membaca Hasil (Langkah 6)

| Hasil di log | Arti | Tindakan |
|---|---|---|
| `alreadyInstalled=true` atau `COMPLETED`, lalu `areModulesAvailable = true` | Modul sudah terpasang di Play Services | Lanjut tes Code Scanner, myBCA, dan GoPay. Jika myBCA/GoPay masih gagal, masalah ada di sisi app tersebut |
| `PENDING` lebih dari 2 menit tanpa berpindah | Unduhan belum dimulai oleh Play Services / Play Store | Cek Wi-Fi, sisa storage, setelan unduh Play Store (*Over any network*), batasan baterai Play Store & Layanan Google Play, lalu restart & ulangi |
| `DOWNLOAD_PAUSED` | Menunggu syarat unduh (Wi-Fi / daya) | Pastikan tersambung Wi-Fi (bukan hotspot metered), colok charger, tunggu |
| `FAILED` dengan `errorCode` (`46000`–`46004` atau lainnya) | Unduh atau pasang modul ditolak/gagal | Catat `errorCode` persis (mis. `46003 INSUFFICIENT_STORAGE` / `46004 METERED_NETWORK_NOT_ALLOWED`), bandingkan RAM bebas |
| `ApiException` status `NETWORK_ERROR` | Masalah koneksi ke server Google | Matikan Private DNS & VPN, coba jaringan Wi-Fi lain |
| `TIMEOUT`, `CANCELED`, atau `INTERRUPTED` | Proses terhenti atau diputus sistem (umumnya RAM) | Tutup semua app lain, restart HP, ulangi; bila perlu cek `logcat` untuk `lowmemorykiller` |
| `INTERNAL_ERROR` atau `ERROR` | Masalah internal Google Play Services / Play Store | Catat versi GMS + Play Store + `errorCode` untuk laporan ke Google ML Kit Issue Tracker |
| App Module Probe berhenti/tertutup sendiri | Proses dihentikan sistem karena memori | Cek `logcat` untuk `lowmemorykiller` / `MIUIScout` |
