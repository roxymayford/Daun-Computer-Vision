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
  String get navHome => 'Beranda';

  @override
  String get navHistory => 'Riwayat';

  @override
  String get navScan => 'Scan';

  @override
  String get navEncyclopedia => 'Ensiklopedia';

  @override
  String get navAbout => 'Tentang';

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
  String get onboardingScrollHint => 'Gulir ke bawah';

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
  String get aboutOfflineModeValue =>
      'Offline penuh untuk scan; cuaca opsional saat online';

  @override
  String get aboutWeatherPrivacyLabel => 'Privasi cuaca';

  @override
  String get aboutWeatherPrivacyValue =>
      'Hanya lokasi kasar (~1 km) atau kota pilihan yang dikirim ke Open-Meteo.';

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
  String get aboutCreatorSectionTitle => 'Pembuat aplikasi';

  @override
  String get aboutCreatorNameLabel => 'Nama';

  @override
  String get aboutCreatorNameValue => 'Raihan Shandi Adrida Meilano';

  @override
  String get aboutCreatorNimLabel => 'NIM';

  @override
  String get aboutCreatorNimValue => '241011401315';

  @override
  String get aboutCreatorClassLabel => 'Kelas';

  @override
  String get aboutCreatorClassValue => '05TPLP023';

  @override
  String get introSubtitle => 'Deteksi daun tomat offline';

  @override
  String get locationChipNone => 'Tambah lokasi';

  @override
  String locationChipValue(String name) {
    return 'Lokasi: $name';
  }

  @override
  String get locationFilterAll => 'Semua';

  @override
  String get locationFilterNone => 'Tanpa lokasi';

  @override
  String get locationSheetTitle => 'Pilih lokasi tanaman';

  @override
  String get locationSheetSubtitle =>
      'Tandai bedeng, pot, atau area kebun agar mudah dipantau.';

  @override
  String get locationCreateLabel => 'Buat lokasi baru';

  @override
  String get locationCreateHint => 'Contoh: Bedeng A atau Pot 1';

  @override
  String get locationCreateButton => 'Tambah';

  @override
  String get locationRenameTooltip => 'Ubah nama lokasi';

  @override
  String get locationDeleteTooltip => 'Hapus lokasi';

  @override
  String get locationRenameTitle => 'Ubah nama lokasi';

  @override
  String get locationRenameConfirm => 'Simpan';

  @override
  String get locationDeleteTitle => 'Hapus lokasi ini?';

  @override
  String locationDeleteBody(String name) {
    return 'Lokasi $name akan dihapus. Riwayat scan tetap ada dan berubah menjadi Tanpa lokasi.';
  }

  @override
  String get locationDeleteConfirm => 'Hapus';

  @override
  String get locationEmptyValidation => 'Nama lokasi tidak boleh kosong.';

  @override
  String get locationTooLongValidation => 'Nama lokasi maksimal 40 karakter.';

  @override
  String get locationDuplicateValidation => 'Nama lokasi sudah dipakai.';

  @override
  String get locationSavedSnack => 'Lokasi diperbarui.';

  @override
  String get locationSaveErrorSnack => 'Lokasi gagal disimpan. Coba lagi.';

  @override
  String get locationCloseSemantic => 'Tutup pilihan lokasi';

  @override
  String get dashboardTitle => 'Beranda';

  @override
  String get dashboardSubtitle => 'Ringkasan kondisi daun tomat Anda.';

  @override
  String get dashboardEmptyTitle => 'Belum ada scan';

  @override
  String get dashboardEmptyBody =>
      'Coba foto daun pertamamu untuk memantau kesehatan tanaman di kebun.';

  @override
  String get dashboardEmptyScanButton => 'Scan daun sekarang';

  @override
  String get dashboardLocationEmptyTitle => 'Belum ada scan di lokasi ini';

  @override
  String get dashboardLocationEmptyBody =>
      'Pilih lokasi lain atau mulai scan baru untuk area ini.';

  @override
  String get dashboardShowAllLocations => 'Lihat semua lokasi';

  @override
  String get dashboardHealthTitle => 'Kesehatan tanaman';

  @override
  String dashboardHealthSummary(int healthy, int sick, int total) {
    return '$healthy sehat, $sick perlu dicek dari $total scan';
  }

  @override
  String get dashboardHealthHealthyLabel => 'Sehat';

  @override
  String get dashboardHealthSickLabel => 'Perlu dicek';

  @override
  String dashboardHealthTotalLabel(int count) {
    return '$count scan';
  }

  @override
  String dashboardHealthDonutSemantic(int percent) {
    return '$percent persen scan menunjukkan daun sehat';
  }

  @override
  String get dashboardLatestTitle => 'Scan terakhir';

  @override
  String get dashboardLatestTreatButton => 'Lihat penanganan';

  @override
  String get dashboardLatestCareButton => 'Tips perawatan';

  @override
  String get dashboardLatestOpenSemantic => 'Buka detail scan terakhir';

  @override
  String get dashboardAttentionTitle => 'Perlu perhatian';

  @override
  String get dashboardAttentionSeeAll => 'Lihat semua';

  @override
  String get dashboardAttentionEmptyTitle => 'Tidak ada yang perlu ditangani';

  @override
  String get dashboardAttentionEmptyBody =>
      'Belum ada gejala berat yang menunggu tindak lanjut.';

  @override
  String get dashboardMarkHandledButton => 'Tandai ditangani';

  @override
  String get dashboardRescanButton => 'Scan ulang';

  @override
  String get dashboardMarkedHandledSnack => 'Scan ditandai sudah ditangani.';

  @override
  String get dashboardUndoButton => 'Batalkan';

  @override
  String get dashboardHandledActionError =>
      'Status penanganan gagal diperbarui.';

  @override
  String get dashboardTrendTitle => 'Tren 7 hari';

  @override
  String get dashboardTrendSubtitle =>
      'Jumlah scan harian di zona waktu perangkat.';

  @override
  String dashboardTrendSemantic(int healthy, int sick) {
    return 'Grafik tren 7 hari: $healthy scan sehat dan $sick scan perlu dicek.';
  }

  @override
  String get dashboardTopDiseasesTitle => 'Penyakit paling sering';

  @override
  String dashboardTopDiseasesCount(int count) {
    return '$count kali';
  }

  @override
  String get dashboardDailyTipTitle => 'Tips hari ini';

  @override
  String get dashboardTipCategoryPhoto => 'Tips foto';

  @override
  String get dashboardTipCategoryCare => 'Tips perawatan';

  @override
  String get dashboardQuickActionsTitle => 'Aksi cepat';

  @override
  String get dashboardQuickScanButton => 'Scan';

  @override
  String get dashboardQuickGalleryButton => 'Galeri';

  @override
  String get historyFilterNeedsAttention => 'Perlu ditangani';

  @override
  String get historyFilterEmptyAttentionTitle =>
      'Tidak ada yang perlu ditangani';

  @override
  String get historyFilterEmptyLocationTitle =>
      'Belum ada riwayat untuk filter ini';

  @override
  String historyHandledBadge(String date) {
    return 'Sudah ditangani · $date';
  }

  @override
  String get historyMarkHandledButton => 'Tandai sudah ditangani';

  @override
  String get historyUnmarkHandledButton => 'Batalkan tanda ditangani';

  @override
  String get historyUnmarkedHandledSnack => 'Tanda ditangani dibatalkan.';

  @override
  String get reminderCardTitle => 'Ingatkan cek ulang dalam';

  @override
  String reminderDayOption(int days) {
    return '$days hari';
  }

  @override
  String get reminderScheduleButton => 'Pasang pengingat';

  @override
  String reminderScheduledTitle(int days) {
    return 'Pengingat dipasang untuk $days hari lagi';
  }

  @override
  String get reminderActiveTitle => 'Pengingat cek ulang aktif';

  @override
  String get reminderCancelButton => 'Batalkan';

  @override
  String get reminderPermissionDisabled => 'Notifikasi mati.';

  @override
  String get reminderOpenSettings => 'Buka pengaturan';

  @override
  String get reminderNotificationTitle => 'Waktunya cek ulang daun tomat';

  @override
  String reminderNotificationBody(String diseaseName) {
    return 'Periksa kembali gejala $diseaseName pada tanamanmu.';
  }

  @override
  String get reminderScheduleError => 'Gagal memasang pengingat.';

  @override
  String get weatherAttribution => 'Weather data by Open-Meteo.com';

  @override
  String get weatherForecastBadge => 'Perkiraan';

  @override
  String get weatherCardTitle => 'Risiko cuaca';

  @override
  String get weatherSetupTitle => 'Lihat risiko cuaca di tempatmu';

  @override
  String get weatherSetupSubtitle =>
      'Pantau kelembapan dan hujan 3 hari ke depan tanpa lokasi presisi.';

  @override
  String get weatherAutoDetectButton => 'Deteksi lokasi';

  @override
  String get weatherManualCityButton => 'Pilih kota';

  @override
  String get weatherAutoLocationLabel => 'Lokasi saat ini';

  @override
  String get weatherChangeLocationButton => 'Ganti';

  @override
  String get weatherRiskLow => 'Rendah';

  @override
  String get weatherRiskMedium => 'Sedang';

  @override
  String get weatherRiskHigh => 'Tinggi';

  @override
  String get weatherReasonHigh =>
      'Kelembapan tinggi dan hujan berturut-turut mendukung perkembangan jamur daun.';

  @override
  String get weatherReasonMediumBoth =>
      'Kelembapan cukup tinggi disertai hujan meningkatkan peluang infeksi ringan sampai sedang.';

  @override
  String get weatherReasonMediumHumidity =>
      'Kelembapan udara cukup tinggi dalam beberapa hari ke depan.';

  @override
  String get weatherReasonMediumRain =>
      'Hujan beberapa hari ke depan dapat memicu percikan spora pada daun.';

  @override
  String get weatherReasonLow =>
      'Kondisi 3 hari ke depan cenderung stabil dan tidak terlalu lembap.';

  @override
  String weatherMetricsSummary(int humidity, int rainDays) {
    return 'Kelembapan maks $humidity% · $rainDays hari hujan';
  }

  @override
  String get weatherRelatedDiseasesLabel => 'Waspadai:';

  @override
  String weatherStaleUpdatedHours(int hours) {
    return 'Diperbarui $hours jam lalu';
  }

  @override
  String get weatherStaleUpdatedRecent => 'Diperbarui kurang dari 1 jam lalu';

  @override
  String get weatherSheetTitle => 'Lokasi cuaca';

  @override
  String get weatherSheetSubtitle =>
      'Deteksi posisi kasar atau cari nama kota. Kamu bisa berganti kapan saja.';

  @override
  String get weatherAutoSectionTitle => 'Deteksi otomatis (lokasi kasar)';

  @override
  String get weatherAutoSectionBody =>
      'Memakai perkiraan lokasi (~1 km) tanpa GPS presisi.';

  @override
  String get weatherAutoNowButton => 'Gunakan lokasi otomatis';

  @override
  String get weatherManualSectionTitle => 'Pilih kota manual';

  @override
  String get weatherManualSearchHint =>
      'Cari kota atau kabupaten (mis. Bandung)';

  @override
  String get weatherManualSearchButton => 'Cari';

  @override
  String get weatherManualEmptyResults =>
      'Kota tidak ditemukan. Coba nama lain.';

  @override
  String get weatherPermissionDenied =>
      'Izin lokasi ditolak. Coba lagi atau pilih kota manual.';

  @override
  String get weatherPermissionPermanent =>
      'Izin lokasi diblokir di pengaturan.';

  @override
  String get weatherServiceDisabled => 'Layanan lokasi perangkat belum aktif.';

  @override
  String get weatherLocationUnavailable =>
      'Gagal mengambil perkiraan lokasi saat ini.';

  @override
  String get weatherOpenAppSettings => 'Buka pengaturan';

  @override
  String get weatherOpenLocationSettings => 'Aktifkan lokasi';

  @override
  String get dashboardHealthStatusGood => 'Kondisi terjaga';

  @override
  String get dashboardHealthStatusWatch => 'Perlu dipantau';

  @override
  String get dashboardHealthDonutCenterHealthy => 'Daun sehat';

  @override
  String get dashboardHealthDonutCenterSick => 'Perlu dicek';

  @override
  String get dashboardBentoHealthySubtitle => 'Hasil sehat';

  @override
  String get dashboardBentoAttentionSubtitle => 'Risiko tinggi';

  @override
  String get dashboardTrendFilterAll => 'Semua';

  @override
  String dashboardTrendTooltipCount(int count) {
    return '$count scan';
  }

  @override
  String dashboardTrendDayBreakdown(String day, int healthy, int sick) {
    return '$day: $healthy sehat, $sick perlu dicek';
  }

  @override
  String get historyGalleryTitle => 'Galeri foto scan';

  @override
  String historyGalleryPosition(int current, int total) {
    return '$current / $total';
  }

  @override
  String get historyGalleryPrevSemantic => 'Foto sebelumnya';

  @override
  String get historyGalleryNextSemantic => 'Foto berikutnya';

  @override
  String historyGalleryOpenDetailSemantic(String className) {
    return 'Buka detail foto $className';
  }

  @override
  String get weatherDiseaseMoreSemantic => 'Tampilkan penyakit lainnya';

  @override
  String get weatherDiseaseLessSemantic => 'Ringkas daftar penyakit';

  @override
  String get weatherDiseaseMoreLabel => 'Lainnya';

  @override
  String get weatherDiseaseSymptomsLabel => 'Gejala utama';

  @override
  String get weatherDiseaseSeeDetail => 'Lihat detail';

  @override
  String get historyCalendarTitle => 'Kalender scan';

  @override
  String get historyCalendarToggleSemantic => 'Buka kalender scan';

  @override
  String get historyGalleryToggleSemantic => 'Kembali ke galeri foto';

  @override
  String get historyCalendarPrevMonthSemantic => 'Bulan sebelumnya';

  @override
  String get historyCalendarNextMonthSemantic => 'Bulan berikutnya';

  @override
  String historyCalendarDaySemantic(String date, int count) {
    return '$date, $count scan';
  }

  @override
  String historyFilterEmptyDateTitle(String date) {
    return 'Belum ada riwayat pada $date';
  }

  @override
  String get aboutCreatorPhotoSemantic => 'Foto pembuat aplikasi';

  @override
  String get aboutClosePreviewSemantic => 'Tutup pratinjau';

  @override
  String get aboutEdaSectionTitle => 'EDA dan evaluasi model';

  @override
  String get aboutEdaPlotsHeading => 'Grafik pelatihan dan evaluasi';

  @override
  String get aboutEdaSplitHeading => 'Komposisi split dataset';

  @override
  String get aboutEdaSourceHeading => 'Sumber dataset';

  @override
  String get aboutEdaClassHeading => 'Distribusi instance per kelas';

  @override
  String get aboutEdaMetricsHeading => 'Ringkasan metrik';

  @override
  String aboutEdaZoomSemantic(String title) {
    return 'Perbesar grafik $title';
  }

  @override
  String get aboutEdaCloseZoomSemantic => 'Tutup pratinjau grafik';

  @override
  String get aboutHyperparamsSectionTitle => 'Hyperparameter';

  @override
  String get aboutHyperparamsTrainingHeading => 'Pelatihan';

  @override
  String get aboutHyperparamsAugmentHeading => 'Augmentasi';

  @override
  String get aboutHyperparamsExportHeading => 'Ekspor model';

  @override
  String get aboutKdSectionTitle => 'Riset Knowledge Distillation';

  @override
  String get aboutKdBaselinesHeading => 'Baseline teacher dan pembanding';

  @override
  String get aboutKdAblationHeading => 'Ablasi GhostNet-1.0 (test · 10 epoch)';

  @override
  String get aboutKdBackboneHeading =>
      'Perbandingan lintas backbone (test · 8 epoch)';

  @override
  String get aboutKdFieldHeading =>
      'Uji domain lapangan nyata (field_test · 43 gambar)';

  @override
  String get aboutKdAdaptiveHeading =>
      'Student adaptif E6 (7 base / 3 novel) dan LiteRT';

  @override
  String get aboutKdHyperparamsHeading => 'Konfigurasi distilasi';

  @override
  String get aboutKdBestBadge => 'Terbaik';

  @override
  String get aboutAdaptiveModelsTitle => 'Model deteksi dan kelas tambahan';

  @override
  String get aboutAdaptiveModelsSubtitle =>
      'Ganti model aktif, pasang paket baru, atau kelola kelas buatan sendiri.';

  @override
  String aboutActiveModelLabel(String name, String version) {
    return 'Model aktif: $name (v$version)';
  }

  @override
  String get modelSwitcherTitle => 'Pilih model deteksi';

  @override
  String get modelSwitcherBackSemantic => 'Kembali dari daftar model';

  @override
  String get modelSwitcherActiveBadge => 'Dipakai sekarang';

  @override
  String get modelSwitcherInstalledBadge => 'Siap offline';

  @override
  String get modelSwitcherNotInstalledBadge => 'Belum terpasang';

  @override
  String get modelSwitcherSupportsCustomBadge => 'Mendukung kelas baru';

  @override
  String get modelSwitcherYoloNotice =>
      'YOLO26n tidak membawa kepala embedding, jadi saat model ini aktif hanya 10 kelas bawaan yang dipakai.';

  @override
  String modelSwitcherSwitchingBanner(String name) {
    return 'Memuat $name di latar belakang. Kamera tetap memakai model sebelumnya sampai siap.';
  }

  @override
  String get modelSwitcherUseButton => 'Pakai model ini';

  @override
  String get modelSwitcherImportZipButton => 'Muat paket .zip';

  @override
  String get modelSwitcherDownloadUrlButton => 'Unduh dari tautan';

  @override
  String get modelSwitcherOpenBankButton => 'Kelola kelas tambahan';

  @override
  String get modelSwitcherZipDialogTitle => 'Muat paket model .zip';

  @override
  String get modelSwitcherZipPathHint =>
      '/storage/emulated/0/Download/student_model.zip';

  @override
  String get modelSwitcherUrlDialogTitle => 'Unduh paket model dari URL';

  @override
  String get modelSwitcherUrlHint => 'https://contoh.id/student_ghostnet.zip';

  @override
  String get modelSwitcherLoadSubmit => 'Validasi dan pasang';

  @override
  String get modelSwitcherPathEmptyError =>
      'Isi jalur atau URL paket model terlebih dahulu.';

  @override
  String get modelSwitcherFileNotFoundError =>
      'Berkas .zip tidak ditemukan di jalur tersebut.';

  @override
  String get modelSwitcherSuccessSnack =>
      'Paket model terpasang setelah lulus cek checksum dan uji coba.';

  @override
  String get prototypeBankTitle => 'Kelas daun tambahan';

  @override
  String get prototypeBankBackSemantic => 'Kembali dari daftar kelas tambahan';

  @override
  String prototypeBankVersionLabel(String modelId, String version) {
    return 'Versi bank: $modelId (v$version)';
  }

  @override
  String get prototypeBankEmptyTitle => 'Belum ada kelas buatan sendiri';

  @override
  String get prototypeBankEmptyBody =>
      'Tambahkan gejala daun baru lewat 3 sampai 10 foto contoh tanpa melatih ulang model.';

  @override
  String get prototypeBankAddButton => 'Tambah kelas baru';

  @override
  String prototypeBankSampleCount(int count) {
    return '$count foto contoh';
  }

  @override
  String get prototypeBankNeedsRecaptureBadge => 'Perlu foto ulang';

  @override
  String get prototypeBankRenameAction => 'Ganti nama';

  @override
  String get prototypeBankDeleteAction => 'Hapus';

  @override
  String get prototypeBankDeleteTitle => 'Hapus kelas tambahan?';

  @override
  String prototypeBankDeleteBody(String name) {
    return 'Kelas \"$name\" akan dihapus dari perangkat tanpa mengubah kelas lain.';
  }

  @override
  String get prototypeBankExportButton => 'Ekspor JSON';

  @override
  String get prototypeBankImportButton => 'Impor JSON';

  @override
  String get prototypeBankImportDialogTitle => 'Tempel JSON bank prototype';

  @override
  String get prototypeBankImportHint => 'Tempel teks JSON hasil ekspor di sini';

  @override
  String get prototypeBankRenameDialogTitle => 'Ubah nama kelas';

  @override
  String get addClassTitle => 'Tambah kelas baru';

  @override
  String get addClassNameLabel => 'Nama penyakit atau kondisi daun';

  @override
  String get addClassNameHint => 'Contoh: Bercak abu-abu';

  @override
  String get addClassNameError => 'Isi nama kelas dulu sebelum menyimpan.';

  @override
  String addClassPhotoRule(int count) {
    return 'Pilih 3 sampai 10 foto daun tomat ($count/10 terpasang).';
  }

  @override
  String get addClassPickCamera => 'Ambil foto';

  @override
  String get addClassPickGallery => 'Dari galeri';

  @override
  String get addClassCropAdjustTitle =>
      'Sesuaikan kotak daun pada contoh terakhir';

  @override
  String get addClassCountError =>
      'Tambahkan minimal 3 foto contoh supaya prototype stabil.';

  @override
  String get addClassSaveButton => 'Simpan kelas';

  @override
  String get addClassSavedSnack =>
      'Kelas baru tersimpan tanpa mengubah kelas lain.';

  @override
  String get resultUnknownPromptTitle =>
      'Gejala belum cocok dengan kelas bawaan';

  @override
  String get resultUnknownPromptBody =>
      'Foto ini berada di luar ambang keyakinan. Simpan sebagai kelas daun tambahan?';

  @override
  String get resultUnknownAddAction => 'Tambah kelas baru';

  @override
  String resultYoloCustomDisabledNote(int count) {
    return 'Kamu punya $count kelas tambahan, tapi saat memakai YOLO26n hanya 10 kelas bawaan yang aktif.';
  }

  @override
  String get adaptiveCommonCancel => 'Batal';

  @override
  String get adaptiveCommonSave => 'Simpan';
}
