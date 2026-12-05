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
  String get resultActionEditWrong => 'Ubah koreksi';

  @override
  String get resultFeedbackRequiresHistory =>
      'Riwayat tidak tersimpan, sehingga koreksi tidak bisa ditambahkan.';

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
  String get encyclopediaLoadError =>
      'Daftar penyakit gagal dimuat dari aset aplikasi.';

  @override
  String get historyGoToScanButton => 'Mulai scan daun';

  @override
  String get historyTitle => 'Riwayat scan';

  @override
  String get historyEmptyTitle => 'Belum ada riwayat scan';

  @override
  String get historyEmptyBody =>
      'Foto daun tomat yang diperiksa akan otomatis tersimpan di ponsel Anda.';

  @override
  String get historyExportSemantic => 'Ekspor data koreksi';

  @override
  String get historyDeleteAllSemantic => 'Hapus semua riwayat';

  @override
  String historyHeroTitleHealthy(int healthyCount, int totalCount) {
    return '$healthyCount dari $totalCount daun tampak sehat';
  }

  @override
  String get historyHeroSubtitle =>
      'Perbandingan hasil pemeriksaan yang tersimpan di ponsel.';

  @override
  String historyHeroRingSemantic(int percent) {
    return '$percent persen hasil pemeriksaan menunjukkan daun sehat';
  }

  @override
  String get historyStatTotalLabel => 'Total scan';

  @override
  String get historyStatAttentionLabel => 'Perlu penanganan';

  @override
  String historyStorageLabel(String size) {
    return 'Penyimpanan lokal: $size';
  }

  @override
  String get historyFilterAll => 'Semua';

  @override
  String historyFilterEmptyTitle(String className) {
    return 'Belum ada riwayat untuk $className';
  }

  @override
  String get historyFilterEmptyBody =>
      'Coba pilih kondisi lain atau tampilkan semua riwayat tersimpan.';

  @override
  String get historyFilterShowAllButton => 'Tampilkan semua';

  @override
  String get historyStatusHealthy => 'Sehat';

  @override
  String get historyStatusDisease => 'Penyakit';

  @override
  String get historyStatusUncertain => 'Kurang yakin';

  @override
  String get historyCorrectedBadge => 'Dikoreksi';

  @override
  String get historySourceCapture => 'Foto kamera';

  @override
  String get historySourceGallery => 'Dari galeri';

  @override
  String get historyLoadError =>
      'Riwayat pemeriksaan gagal dimuat dari penyimpanan lokal.';

  @override
  String get historySaveFailedSnack =>
      'Hasil tampil, tetapi gagal disimpan ke riwayat lokal.';

  @override
  String get historyDeleteOneButton => 'Hapus riwayat';

  @override
  String get historyDeleteOneSemantic => 'Hapus riwayat ini';

  @override
  String get historyDeleteOneDialogTitle => 'Hapus riwayat scan ini?';

  @override
  String historyDeleteOneDialogBody(String className) {
    return 'Foto dan hasil pemeriksaan untuk $className akan dihapus permanen dari ponsel.';
  }

  @override
  String get historyDeleteOneConfirm => 'Hapus';

  @override
  String get historyDeleteAllDialogTitle => 'Hapus semua riwayat scan?';

  @override
  String historyDeleteAllDialogBody(int count) {
    return 'Semua $count riwayat beserta foto dan thumbnail tersimpan akan dihapus permanen.';
  }

  @override
  String get historyDeleteAllConfirm => 'Hapus semua';

  @override
  String get historyDeleteCancel => 'Batal';

  @override
  String get historyDeletedOneSnack => 'Satu riwayat berhasil dihapus.';

  @override
  String get historyDeletedAllSnack => 'Semua riwayat berhasil dihapus.';

  @override
  String get historyDeleteFailedSnack => 'Riwayat gagal dihapus. Coba lagi.';

  @override
  String get historyDetailTitle => 'Detail riwayat';

  @override
  String get historyDetailBackSemantic => 'Kembali ke riwayat';

  @override
  String get historyDetailNotFoundTitle => 'Riwayat tidak ditemukan';

  @override
  String get historyDetailNotFoundBody =>
      'Entri riwayat ini mungkin sudah dihapus dari penyimpanan lokal.';

  @override
  String get historyDetailImageMissing =>
      'Berkas foto tidak ditemukan di penyimpanan lokal.';

  @override
  String get photoTipsTitle => 'Tips memotret daun tomat';

  @override
  String get photoTipsSubtitle =>
      'Ikuti empat langkah ini agar hasil pemeriksaan lebih tepat.';

  @override
  String get photoTipsCloseSemantic => 'Tutup tips foto';

  @override
  String get photoTipsDoneButton => 'Mengerti';

  @override
  String get photoTipFrameTitle => 'Satu daun penuh di bingkai';

  @override
  String get photoTipFrameBody =>
      'Arahkan kamera ke satu daun tomat sampai mengisi sebagian besar bingkai panduan.';

  @override
  String get photoTipDistanceTitle => 'Jarak sekitar 20 sampai 30 cm';

  @override
  String get photoTipDistanceBody =>
      'Dekatkan kamera secukupnya supaya bercak dan warna daun terlihat jelas.';

  @override
  String get photoTipLightTitle => 'Cahaya cukup, jangan lawan matahari';

  @override
  String get photoTipLightBody =>
      'Ambil foto di tempat terang dengan sumber cahaya di belakang atau samping Anda.';

  @override
  String get photoTipSteadyTitle => 'Tahan tangan agar tidak blur';

  @override
  String get photoTipSteadyBody =>
      'Tunggu kamera fokus sejenak lalu tekan tombol ambil foto.';

  @override
  String onboardingProgressSemantic(int step, int total) {
    return 'Langkah $step dari $total';
  }

  @override
  String get onboardingSlide1TitleBefore => 'Periksa daun ';

  @override
  String get onboardingSlide1TitleAfter => 'tomat tanpa internet';

  @override
  String get onboardingSlide1Body =>
      'Arahkan kamera ke daun tomat untuk mengenali gejala penyakit dan melihat langkah penanganan langsung di ponsel.';

  @override
  String get onboardingCalloutHealthy => 'Sehat';

  @override
  String get onboardingCalloutEarlyBlight => 'Bercak kering';

  @override
  String get onboardingCalloutLateBlight => 'Hawar daun';

  @override
  String get onboardingSlide2TitleBefore => 'Foto satu ';

  @override
  String get onboardingSlide2TitleAfter => 'daun dengan jelas';

  @override
  String get onboardingSlide2Body =>
      'Isi bingkai dengan satu daun tomat pada jarak 20 sampai 30 cm, cari cahaya yang cukup, lalu tahan tangan sebentar.';

  @override
  String get onboardingSlide2RuleFrame => 'Satu daun di bingkai';

  @override
  String get onboardingSlide2RuleDistance => 'Jarak 20 sampai 30 cm';

  @override
  String get onboardingSlide2RuleLight => 'Cahaya terang dan stabil';

  @override
  String get onboardingSlide3TitleBefore => 'Alat bantu ';

  @override
  String get onboardingSlide3TitleAfter => 'pengenalan awal';

  @override
  String get onboardingSlide3Body =>
      'Hasil deteksi membantu Anda mengenali gejala lebih cepat, bukan diagnosis pasti atau pengganti saran penyuluh pertanian.';

  @override
  String get onboardingDisclaimerCardTitle => 'Perlu diingat';

  @override
  String get onboardingDisclaimerCardBody =>
      'Jika gejala menyebar cepat atau hasil tetap kurang yakin, periksa bersama penyuluh atau petugas pertanian setempat.';

  @override
  String get onboardingBackSemantic => 'Kembali ke langkah sebelumnya';

  @override
  String get onboardingNextButton => 'Lanjut';

  @override
  String get onboardingStartButton => 'Mulai';

  @override
  String get onboardingStartSemantic =>
      'Mulai memindai daun tomat, geser ke kanan atau ketuk tombol ini';

  @override
  String get feedbackSheetTitle => 'Koreksi hasil';

  @override
  String get feedbackSheetSubtitle =>
      'Pilih kondisi daun yang benar menurut pengamatan Anda untuk membantu perbaikan model.';

  @override
  String get feedbackCloseSemantic => 'Tutup lembar koreksi';

  @override
  String get feedbackLabelNotTomato => 'Bukan daun tomat';

  @override
  String get feedbackLabelUnknown => 'Tidak tahu';

  @override
  String get feedbackLabelValidationError =>
      'Pilih salah satu label terlebih dahulu.';

  @override
  String get feedbackNoteLabel => 'Catatan tambahan (opsional)';

  @override
  String get feedbackNoteHint =>
      'Misalnya kondisi cahaya, gejala lain, atau jenis tanaman.';

  @override
  String get feedbackSubmitButton => 'Simpan koreksi';

  @override
  String get feedbackSavedSnack => 'Koreksi tersimpan di ponsel.';

  @override
  String get feedbackSaveError => 'Koreksi gagal disimpan. Coba lagi.';

  @override
  String get exportTitle => 'Ekspor koreksi';

  @override
  String get exportBackSemantic => 'Kembali ke riwayat';

  @override
  String exportSummaryTitle(int count) {
    return '$count data koreksi siap diekspor';
  }

  @override
  String get exportSummaryBody =>
      'Berkas ZIP berisi file feedback.json beserta foto daun yang sudah dikoreksi. Aplikasi tidak menyertakan identitas atau lokasi.';

  @override
  String get exportEmptyTitle => 'Belum ada data koreksi';

  @override
  String get exportEmptyBody =>
      'Beri koreksi lewat tombol Hasil salah pada hasil pemeriksaan atau detail riwayat sebelum mengekspor ZIP.';

  @override
  String get exportCreateButton => 'Buat ZIP dan bagikan';

  @override
  String get exportShareAgainButton => 'Bagikan ulang';

  @override
  String get exportCreatingLabel => 'Membuat berkas ZIP...';

  @override
  String get exportReadyTitle => 'Berkas ZIP siap dibagikan';

  @override
  String exportReadyFileInfo(String fileName, String size) {
    return '$fileName ($size)';
  }

  @override
  String get exportErrorTitle => 'Gagal membuat atau membagikan ZIP';

  @override
  String get exportShareSubject => 'Data koreksi daun tomat tomasick';

  @override
  String exportShareText(int count) {
    return 'Lampiran berisi $count data koreksi dan foto untuk evaluasi model tomasick.';
  }

  @override
  String get exportShareFailed =>
      'Jendela bagikan tidak dapat dibuka. Berkas ZIP tersimpan di perangkat.';

  @override
  String get aboutTitle => 'Tentang aplikasi';

  @override
  String get aboutBackSemantic => 'Kembali';

  @override
  String get aboutTagline =>
      'Deteksi penyakit daun tomat offline langsung di perangkat.';

  @override
  String get aboutAppVersionLabel => 'Versi aplikasi';

  @override
  String get aboutModelVersionLabel => 'Versi model';

  @override
  String get aboutOfflineModeLabel => 'Mode kerja';

  @override
  String get aboutOfflineModeValue => '100% offline tanpa internet';

  @override
  String get aboutDisclaimerTitle => 'Alat bantu pengenalan awal';

  @override
  String get aboutDisclaimerBody =>
      'tomasick membantu mengenali gejala daun tomat lebih cepat, bukan diagnosis pasti atau pengganti saran penyuluh pertanian setempat.';

  @override
  String get aboutModelSectionTitle => 'Model dan dataset';

  @override
  String get aboutModelArchitecture =>
      'Arsitektur model: Ultralytics YOLO26n (LiteRT w8a32, end2end, 10 kelas daun tomat)';

  @override
  String get aboutDatasetRoboflow =>
      'Sumber awal Roboflow: tomato-leaf-diseases-0n4pp/tomato-n9beu (v4)';

  @override
  String get aboutDatasetMerged =>
      'Dataset latih gabungan: 17.936 gambar unik dari sumber terbuka Kaggle dan PlantDoc';

  @override
  String get aboutLicenseSectionTitle => 'Lisensi dan atribusi';

  @override
  String get aboutLicenseUltralytics =>
      'Mesin deteksi Ultralytics YOLO dan plugin ultralytics_yolo berlisensi AGPL-3.0.';

  @override
  String get aboutLicenseFont =>
      'Huruf antarmuka memakai Plus Jakarta Sans di bawah lisensi SIL OFL 1.1.';

  @override
  String get aboutViewLicensesButton => 'Lihat lisensi pustaka';
}
