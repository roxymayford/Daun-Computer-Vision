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
  String get scanCaptureError =>
      'Foto gagal diambil. Coba arahkan ulang ke daun lalu tekan lagi.';

  @override
  String get scanGalleryError =>
      'Foto dari galeri tidak bisa dibuka. Coba pilih foto lain.';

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
  String get resultTitle => 'Hasil pemeriksaan';

  @override
  String get resultBackSemantic => 'Kembali ke kamera';

  @override
  String get resultAnalyzing => 'Sedang memeriksa foto daun...';

  @override
  String get resultConfidentDisease => 'Terindikasi penyakit';

  @override
  String get resultConfidentHealthy => 'Daun tampak sehat';

  @override
  String get resultHealthySubtitle =>
      'Tidak terlihat gejala penyakit pada daun di foto ini.';

  @override
  String get resultUncertainBanner =>
      'Hasil kurang yakin. Foto ulang lebih dekat dengan cahaya cukup.';

  @override
  String get resultUncertainTitle => 'Kemungkinan kondisi daun';

  @override
  String resultConfidenceLabel(int percent) {
    return 'Tingkat keyakinan $percent%';
  }

  @override
  String resultMultiBoxNote(int count) {
    return '$count area daun terdeteksi pada foto ini.';
  }

  @override
  String get resultActionTreat => 'Lihat penanganan';

  @override
  String get resultActionCareTips => 'Tips perawatan';

  @override
  String get resultActionRetake => 'Foto ulang';

  @override
  String get resultActionWrong => 'Hasil salah?';

  @override
  String get resultFeedbackSoon =>
      'Fitur koreksi hasil akan hadir pada pembaruan berikutnya.';

  @override
  String get resultNotDetectedTitle => 'Tidak menemukan daun tomat';

  @override
  String get resultNotDetectedBody =>
      'Coba foto lebih dekat ke satu daun tomat dengan cahaya yang cukup dan tidak blur.';

  @override
  String get resultNotDetectedTipsButton => 'Lihat tips foto';

  @override
  String get resultErrorTitle => 'Foto tidak dapat diproses';

  @override
  String get resultErrorDecode =>
      'Berkas foto rusak atau formatnya tidak didukung. Coba ambil atau pilih foto lain.';

  @override
  String get resultErrorModel =>
      'Model deteksi gagal membaca foto. Tutup lalu buka ulang aplikasi.';

  @override
  String get resultBackButton => 'Kembali';

  @override
  String resultBoxesSemantic(int count) {
    return '$count kotak deteksi pada foto';
  }

  @override
  String get diseaseInfoTitle => 'Info penyakit';

  @override
  String diseaseSeverityLabel(String severity) {
    return 'Tingkat risiko: $severity';
  }

  @override
  String get diseaseSeverityNone => 'Sehat';

  @override
  String get diseaseSeverityLow => 'Rendah';

  @override
  String get diseaseSeverityMedium => 'Sedang';

  @override
  String get diseaseSeverityHigh => 'Tinggi';

  @override
  String get diseaseSectionSymptoms => 'Gejala';

  @override
  String get diseaseSectionCause => 'Penyebab';

  @override
  String get diseaseSectionTreatment => 'Penanganan';

  @override
  String get diseaseSectionPrevention => 'Pencegahan';

  @override
  String get diseaseSectionSeeExpert => 'Kapan harus ke penyuluh';

  @override
  String get diseaseSectionSources => 'Sumber rujukan';

  @override
  String get diseaseDisclaimerNote =>
      'Informasi ini adalah rangkuman dari rujukan pertanian untuk pengenalan awal, bukan diagnosis pasti atau pengganti saran penyuluh.';

  @override
  String get diseaseMissingTitle => 'Data penyakit belum tersedia';

  @override
  String diseaseMissingBody(String className) {
    return 'Detail untuk kondisi $className belum ditemukan di data aplikasi.';
  }

  @override
  String get encyclopediaTitle => 'Ensiklopedia penyakit';

  @override
  String get encyclopediaSubtitle =>
      'Kenali gejala, penyebab, dan langkah awal untuk 10 kondisi daun tomat.';

  @override
  String get encyclopediaAboutSemantic => 'Tentang aplikasi';

  @override
  String get encyclopediaAboutSoon =>
      'Halaman Tentang akan tersedia pada pembaruan berikutnya.';

  @override
  String get encyclopediaLoadError =>
      'Daftar penyakit gagal dimuat dari aset aplikasi.';

  @override
  String get historyPlaceholderTitle => 'Riwayat scan';

  @override
  String get historyPlaceholderBody =>
      'Foto hasil pemeriksaan yang tersimpan di ponsel akan tampil di halaman ini.';

  @override
  String get historyGoToScanButton => 'Mulai scan daun';
}
