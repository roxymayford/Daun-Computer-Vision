// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'tomasick';

  @override
  String get navHistory => 'Riwayat';

  @override
  String get navScan => 'Scan';

  @override
  String get navEncyclopedia => 'Ensiklopedia';

  @override
  String get navScanSemantic => 'Buka layar pemindai daun tomat';

  @override
  String get classBacterialSpot => 'Bercak bakteri';

  @override
  String get classEarlyBlight => 'Bercak kering (early blight)';

  @override
  String get classHealthy => 'Sehat';

  @override
  String get classLateBlight => 'Hawar daun (late blight)';

  @override
  String get classLeafMold => 'Kapang daun';

  @override
  String get classMosaicVirus => 'Virus mosaik';

  @override
  String get classSeptoriaSpot => 'Bercak septoria';

  @override
  String get classSpottedSpiderMites => 'Tungau laba-laba';

  @override
  String get classTargetSpot => 'Bercak target';

  @override
  String get classYellowLeafCurl => 'Keriting daun kuning (TYLCV)';

  @override
  String get scanGuidePrompt => 'Arahkan ke satu daun tomat, lebih dekat';

  @override
  String get scanTipsButton => 'Tips foto';

  @override
  String get scanTorchOn => 'Matikan senter';

  @override
  String get scanTorchOff => 'Nyalakan senter';

  @override
  String get scanGalleryButton => 'Galeri';

  @override
  String get scanCaptureButton => 'Ambil foto';

  @override
  String get scanLoadingCamera => 'Menyiapkan kamera dan model...';

  @override
  String get scanModelLoadError =>
      'Model deteksi gagal dimuat. Tutup lalu buka ulang aplikasi.';

  @override
  String get scanCameraError =>
      'Kamera tidak dapat dibuka atau sedang dipakai aplikasi lain.';

  @override
  String get scanRetryButton => 'Coba lagi';

  @override
  String get scanStatusHealthy => 'Daun tampak sehat';

  @override
  String get scanStatusDisease => 'Terindikasi penyakit';

  @override
  String get scanStatusUncertain => 'Kurang yakin, coba lebih dekat';

  @override
  String get scanFeatureNextMilestone =>
      'Analisis foto diam akan aktif setelah tahap berikutnya selesai.';

  @override
  String get scanTipsPreviewMessage =>
      'Pastikan satu daun tomat masuk penuh ke bingkai dengan cahaya cukup dan tangan stabil.';

  @override
  String scanDetectionLabel(String className, int percent) {
    return '$className $percent%';
  }

  @override
  String get permissionDeniedTitle => 'Izinkan kamera untuk memindai daun';

  @override
  String get permissionDeniedBody =>
      'Kamera dipakai langsung di ponsel untuk memeriksa daun tomat tanpa koneksi internet. Anda masih bisa memilih foto dari galeri.';

  @override
  String get permissionAllowCameraButton => 'Izinkan kamera';

  @override
  String get permissionOpenSettingsButton => 'Buka pengaturan';

  @override
  String get permissionPickGalleryButton => 'Pilih dari galeri';

  @override
  String get historyPlaceholderTitle => 'Riwayat scan';

  @override
  String get historyPlaceholderBody =>
      'Foto hasil pemeriksaan yang tersimpan di ponsel akan tampil di halaman ini.';

  @override
  String get historyGoToScanButton => 'Mulai scan daun';

  @override
  String get encyclopediaPlaceholderTitle => 'Ensiklopedia penyakit';

  @override
  String get encyclopediaPlaceholderBody =>
      'Panduan gejala dan penanganan 10 kondisi daun tomat akan tampil di sini.';

  @override
  String get encyclopediaClassesHeader => 'Kelas yang dikenali model';
}
