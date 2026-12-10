// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('id')];

  /// No description provided for @appTitle.
  ///
  /// In id, this message translates to:
  /// **'tomasick'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get navHome;

  /// No description provided for @navHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat'**
  String get navHistory;

  /// No description provided for @navScan.
  ///
  /// In id, this message translates to:
  /// **'Scan'**
  String get navScan;

  /// No description provided for @navEncyclopedia.
  ///
  /// In id, this message translates to:
  /// **'Ensiklopedia'**
  String get navEncyclopedia;

  /// No description provided for @navAbout.
  ///
  /// In id, this message translates to:
  /// **'Tentang'**
  String get navAbout;

  /// No description provided for @navScanSemantic.
  ///
  /// In id, this message translates to:
  /// **'Buka layar pemindai daun tomat'**
  String get navScanSemantic;

  /// No description provided for @classBacterialSpot.
  ///
  /// In id, this message translates to:
  /// **'Bercak bakteri'**
  String get classBacterialSpot;

  /// No description provided for @classEarlyBlight.
  ///
  /// In id, this message translates to:
  /// **'Bercak kering (early blight)'**
  String get classEarlyBlight;

  /// No description provided for @classHealthy.
  ///
  /// In id, this message translates to:
  /// **'Sehat'**
  String get classHealthy;

  /// No description provided for @classLateBlight.
  ///
  /// In id, this message translates to:
  /// **'Hawar daun (late blight)'**
  String get classLateBlight;

  /// No description provided for @classLeafMold.
  ///
  /// In id, this message translates to:
  /// **'Kapang daun'**
  String get classLeafMold;

  /// No description provided for @classMosaicVirus.
  ///
  /// In id, this message translates to:
  /// **'Virus mosaik'**
  String get classMosaicVirus;

  /// No description provided for @classSeptoriaSpot.
  ///
  /// In id, this message translates to:
  /// **'Bercak septoria'**
  String get classSeptoriaSpot;

  /// No description provided for @classSpottedSpiderMites.
  ///
  /// In id, this message translates to:
  /// **'Tungau laba-laba'**
  String get classSpottedSpiderMites;

  /// No description provided for @classTargetSpot.
  ///
  /// In id, this message translates to:
  /// **'Bercak target'**
  String get classTargetSpot;

  /// No description provided for @classYellowLeafCurl.
  ///
  /// In id, this message translates to:
  /// **'Keriting daun kuning (TYLCV)'**
  String get classYellowLeafCurl;

  /// No description provided for @scanGuidePrompt.
  ///
  /// In id, this message translates to:
  /// **'Arahkan ke satu daun tomat, lebih dekat'**
  String get scanGuidePrompt;

  /// No description provided for @scanTipsButton.
  ///
  /// In id, this message translates to:
  /// **'Tips foto'**
  String get scanTipsButton;

  /// No description provided for @scanTorchOn.
  ///
  /// In id, this message translates to:
  /// **'Matikan senter'**
  String get scanTorchOn;

  /// No description provided for @scanTorchOff.
  ///
  /// In id, this message translates to:
  /// **'Nyalakan senter'**
  String get scanTorchOff;

  /// No description provided for @scanGalleryButton.
  ///
  /// In id, this message translates to:
  /// **'Galeri'**
  String get scanGalleryButton;

  /// No description provided for @scanCaptureButton.
  ///
  /// In id, this message translates to:
  /// **'Ambil foto'**
  String get scanCaptureButton;

  /// No description provided for @scanLoadingCamera.
  ///
  /// In id, this message translates to:
  /// **'Menyiapkan kamera dan model...'**
  String get scanLoadingCamera;

  /// No description provided for @scanModelLoadError.
  ///
  /// In id, this message translates to:
  /// **'Model deteksi gagal dimuat. Tutup lalu buka ulang aplikasi.'**
  String get scanModelLoadError;

  /// No description provided for @scanCameraError.
  ///
  /// In id, this message translates to:
  /// **'Kamera tidak dapat dibuka atau sedang dipakai aplikasi lain.'**
  String get scanCameraError;

  /// No description provided for @scanRetryButton.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get scanRetryButton;

  /// No description provided for @scanStatusHealthy.
  ///
  /// In id, this message translates to:
  /// **'Daun tampak sehat'**
  String get scanStatusHealthy;

  /// No description provided for @scanStatusDisease.
  ///
  /// In id, this message translates to:
  /// **'Terindikasi penyakit'**
  String get scanStatusDisease;

  /// No description provided for @scanStatusUncertain.
  ///
  /// In id, this message translates to:
  /// **'Kurang yakin, coba lebih dekat'**
  String get scanStatusUncertain;

  /// No description provided for @scanCaptureError.
  ///
  /// In id, this message translates to:
  /// **'Foto gagal diambil. Coba arahkan ulang ke daun lalu tekan lagi.'**
  String get scanCaptureError;

  /// No description provided for @scanGalleryError.
  ///
  /// In id, this message translates to:
  /// **'Foto dari galeri tidak bisa dibuka. Coba pilih foto lain.'**
  String get scanGalleryError;

  /// No description provided for @scanDetectionLabel.
  ///
  /// In id, this message translates to:
  /// **'{className} {percent}%'**
  String scanDetectionLabel(String className, int percent);

  /// No description provided for @permissionDeniedTitle.
  ///
  /// In id, this message translates to:
  /// **'Izinkan kamera untuk memindai daun'**
  String get permissionDeniedTitle;

  /// No description provided for @permissionDeniedBody.
  ///
  /// In id, this message translates to:
  /// **'Kamera dipakai langsung di ponsel untuk memeriksa daun tomat tanpa koneksi internet. Anda masih bisa memilih foto dari galeri.'**
  String get permissionDeniedBody;

  /// No description provided for @permissionAllowCameraButton.
  ///
  /// In id, this message translates to:
  /// **'Izinkan kamera'**
  String get permissionAllowCameraButton;

  /// No description provided for @permissionOpenSettingsButton.
  ///
  /// In id, this message translates to:
  /// **'Buka pengaturan'**
  String get permissionOpenSettingsButton;

  /// No description provided for @permissionPickGalleryButton.
  ///
  /// In id, this message translates to:
  /// **'Pilih dari galeri'**
  String get permissionPickGalleryButton;

  /// No description provided for @resultTitle.
  ///
  /// In id, this message translates to:
  /// **'Hasil pemeriksaan'**
  String get resultTitle;

  /// No description provided for @resultBackSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke kamera'**
  String get resultBackSemantic;

  /// No description provided for @resultAnalyzing.
  ///
  /// In id, this message translates to:
  /// **'Sedang memeriksa foto daun...'**
  String get resultAnalyzing;

  /// No description provided for @resultConfidentDisease.
  ///
  /// In id, this message translates to:
  /// **'Terindikasi penyakit'**
  String get resultConfidentDisease;

  /// No description provided for @resultConfidentHealthy.
  ///
  /// In id, this message translates to:
  /// **'Daun tampak sehat'**
  String get resultConfidentHealthy;

  /// No description provided for @resultHealthySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tidak terlihat gejala penyakit pada daun di foto ini.'**
  String get resultHealthySubtitle;

  /// No description provided for @resultUncertainBanner.
  ///
  /// In id, this message translates to:
  /// **'Hasil kurang yakin. Foto ulang lebih dekat dengan cahaya cukup.'**
  String get resultUncertainBanner;

  /// No description provided for @resultUncertainTitle.
  ///
  /// In id, this message translates to:
  /// **'Kemungkinan kondisi daun'**
  String get resultUncertainTitle;

  /// No description provided for @resultConfidenceLabel.
  ///
  /// In id, this message translates to:
  /// **'Tingkat keyakinan {percent}%'**
  String resultConfidenceLabel(int percent);

  /// No description provided for @resultMultiBoxNote.
  ///
  /// In id, this message translates to:
  /// **'{count} area daun terdeteksi pada foto ini.'**
  String resultMultiBoxNote(int count);

  /// No description provided for @resultActionTreat.
  ///
  /// In id, this message translates to:
  /// **'Lihat penanganan'**
  String get resultActionTreat;

  /// No description provided for @resultActionCareTips.
  ///
  /// In id, this message translates to:
  /// **'Tips perawatan'**
  String get resultActionCareTips;

  /// No description provided for @resultActionRetake.
  ///
  /// In id, this message translates to:
  /// **'Foto ulang'**
  String get resultActionRetake;

  /// No description provided for @resultActionWrong.
  ///
  /// In id, this message translates to:
  /// **'Hasil salah?'**
  String get resultActionWrong;

  /// No description provided for @resultActionEditWrong.
  ///
  /// In id, this message translates to:
  /// **'Ubah koreksi'**
  String get resultActionEditWrong;

  /// No description provided for @resultFeedbackRequiresHistory.
  ///
  /// In id, this message translates to:
  /// **'Riwayat tidak tersimpan, sehingga koreksi tidak bisa ditambahkan.'**
  String get resultFeedbackRequiresHistory;

  /// No description provided for @resultNotDetectedTitle.
  ///
  /// In id, this message translates to:
  /// **'Tidak menemukan daun tomat'**
  String get resultNotDetectedTitle;

  /// No description provided for @resultNotDetectedBody.
  ///
  /// In id, this message translates to:
  /// **'Coba foto lebih dekat ke satu daun tomat dengan cahaya yang cukup dan tidak blur.'**
  String get resultNotDetectedBody;

  /// No description provided for @resultNotDetectedTipsButton.
  ///
  /// In id, this message translates to:
  /// **'Lihat tips foto'**
  String get resultNotDetectedTipsButton;

  /// No description provided for @resultErrorTitle.
  ///
  /// In id, this message translates to:
  /// **'Foto tidak dapat diproses'**
  String get resultErrorTitle;

  /// No description provided for @resultErrorDecode.
  ///
  /// In id, this message translates to:
  /// **'Berkas foto rusak atau formatnya tidak didukung. Coba ambil atau pilih foto lain.'**
  String get resultErrorDecode;

  /// No description provided for @resultErrorModel.
  ///
  /// In id, this message translates to:
  /// **'Model deteksi gagal membaca foto. Tutup lalu buka ulang aplikasi.'**
  String get resultErrorModel;

  /// No description provided for @resultBackButton.
  ///
  /// In id, this message translates to:
  /// **'Kembali'**
  String get resultBackButton;

  /// No description provided for @resultBoxesSemantic.
  ///
  /// In id, this message translates to:
  /// **'{count} kotak deteksi pada foto'**
  String resultBoxesSemantic(int count);

  /// No description provided for @diseaseInfoTitle.
  ///
  /// In id, this message translates to:
  /// **'Info penyakit'**
  String get diseaseInfoTitle;

  /// No description provided for @diseaseSeverityLabel.
  ///
  /// In id, this message translates to:
  /// **'Tingkat risiko: {severity}'**
  String diseaseSeverityLabel(String severity);

  /// No description provided for @diseaseSeverityNone.
  ///
  /// In id, this message translates to:
  /// **'Sehat'**
  String get diseaseSeverityNone;

  /// No description provided for @diseaseSeverityLow.
  ///
  /// In id, this message translates to:
  /// **'Rendah'**
  String get diseaseSeverityLow;

  /// No description provided for @diseaseSeverityMedium.
  ///
  /// In id, this message translates to:
  /// **'Sedang'**
  String get diseaseSeverityMedium;

  /// No description provided for @diseaseSeverityHigh.
  ///
  /// In id, this message translates to:
  /// **'Tinggi'**
  String get diseaseSeverityHigh;

  /// No description provided for @diseaseSectionSymptoms.
  ///
  /// In id, this message translates to:
  /// **'Gejala'**
  String get diseaseSectionSymptoms;

  /// No description provided for @diseaseSectionCause.
  ///
  /// In id, this message translates to:
  /// **'Penyebab'**
  String get diseaseSectionCause;

  /// No description provided for @diseaseSectionTreatment.
  ///
  /// In id, this message translates to:
  /// **'Penanganan'**
  String get diseaseSectionTreatment;

  /// No description provided for @diseaseSectionPrevention.
  ///
  /// In id, this message translates to:
  /// **'Pencegahan'**
  String get diseaseSectionPrevention;

  /// No description provided for @diseaseSectionSeeExpert.
  ///
  /// In id, this message translates to:
  /// **'Kapan harus ke penyuluh'**
  String get diseaseSectionSeeExpert;

  /// No description provided for @diseaseSectionSources.
  ///
  /// In id, this message translates to:
  /// **'Sumber rujukan'**
  String get diseaseSectionSources;

  /// No description provided for @diseaseDisclaimerNote.
  ///
  /// In id, this message translates to:
  /// **'Informasi ini adalah rangkuman dari rujukan pertanian untuk pengenalan awal, bukan diagnosis pasti atau pengganti saran penyuluh.'**
  String get diseaseDisclaimerNote;

  /// No description provided for @diseaseMissingTitle.
  ///
  /// In id, this message translates to:
  /// **'Data penyakit belum tersedia'**
  String get diseaseMissingTitle;

  /// No description provided for @diseaseMissingBody.
  ///
  /// In id, this message translates to:
  /// **'Detail untuk kondisi {className} belum ditemukan di data aplikasi.'**
  String diseaseMissingBody(String className);

  /// No description provided for @encyclopediaTitle.
  ///
  /// In id, this message translates to:
  /// **'Ensiklopedia penyakit'**
  String get encyclopediaTitle;

  /// No description provided for @encyclopediaSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Kenali gejala, penyebab, dan langkah awal untuk 10 kondisi daun tomat.'**
  String get encyclopediaSubtitle;

  /// No description provided for @encyclopediaAboutSemantic.
  ///
  /// In id, this message translates to:
  /// **'Tentang aplikasi'**
  String get encyclopediaAboutSemantic;

  /// No description provided for @encyclopediaLoadError.
  ///
  /// In id, this message translates to:
  /// **'Daftar penyakit gagal dimuat dari aset aplikasi.'**
  String get encyclopediaLoadError;

  /// No description provided for @historyGoToScanButton.
  ///
  /// In id, this message translates to:
  /// **'Mulai scan daun'**
  String get historyGoToScanButton;

  /// No description provided for @historyTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat scan'**
  String get historyTitle;

  /// No description provided for @historyEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada riwayat scan'**
  String get historyEmptyTitle;

  /// No description provided for @historyEmptyBody.
  ///
  /// In id, this message translates to:
  /// **'Foto daun tomat yang diperiksa akan otomatis tersimpan di ponsel Anda.'**
  String get historyEmptyBody;

  /// No description provided for @historyExportSemantic.
  ///
  /// In id, this message translates to:
  /// **'Ekspor data koreksi'**
  String get historyExportSemantic;

  /// No description provided for @historyDeleteAllSemantic.
  ///
  /// In id, this message translates to:
  /// **'Hapus semua riwayat'**
  String get historyDeleteAllSemantic;

  /// No description provided for @historyHeroTitleHealthy.
  ///
  /// In id, this message translates to:
  /// **'{healthyCount} dari {totalCount} daun tampak sehat'**
  String historyHeroTitleHealthy(int healthyCount, int totalCount);

  /// No description provided for @historyHeroSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Perbandingan hasil pemeriksaan yang tersimpan di ponsel.'**
  String get historyHeroSubtitle;

  /// No description provided for @historyHeroRingSemantic.
  ///
  /// In id, this message translates to:
  /// **'{percent} persen hasil pemeriksaan menunjukkan daun sehat'**
  String historyHeroRingSemantic(int percent);

  /// No description provided for @historyStatTotalLabel.
  ///
  /// In id, this message translates to:
  /// **'Total scan'**
  String get historyStatTotalLabel;

  /// No description provided for @historyStatAttentionLabel.
  ///
  /// In id, this message translates to:
  /// **'Perlu penanganan'**
  String get historyStatAttentionLabel;

  /// No description provided for @historyStorageLabel.
  ///
  /// In id, this message translates to:
  /// **'Penyimpanan lokal: {size}'**
  String historyStorageLabel(String size);

  /// No description provided for @historyFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get historyFilterAll;

  /// No description provided for @historyFilterEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada riwayat untuk {className}'**
  String historyFilterEmptyTitle(String className);

  /// No description provided for @historyFilterEmptyBody.
  ///
  /// In id, this message translates to:
  /// **'Coba pilih kondisi lain atau tampilkan semua riwayat tersimpan.'**
  String get historyFilterEmptyBody;

  /// No description provided for @historyFilterShowAllButton.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan semua'**
  String get historyFilterShowAllButton;

  /// No description provided for @historyStatusHealthy.
  ///
  /// In id, this message translates to:
  /// **'Sehat'**
  String get historyStatusHealthy;

  /// No description provided for @historyStatusDisease.
  ///
  /// In id, this message translates to:
  /// **'Penyakit'**
  String get historyStatusDisease;

  /// No description provided for @historyStatusUncertain.
  ///
  /// In id, this message translates to:
  /// **'Kurang yakin'**
  String get historyStatusUncertain;

  /// No description provided for @historyCorrectedBadge.
  ///
  /// In id, this message translates to:
  /// **'Dikoreksi'**
  String get historyCorrectedBadge;

  /// No description provided for @historySourceCapture.
  ///
  /// In id, this message translates to:
  /// **'Foto kamera'**
  String get historySourceCapture;

  /// No description provided for @historySourceGallery.
  ///
  /// In id, this message translates to:
  /// **'Dari galeri'**
  String get historySourceGallery;

  /// No description provided for @historyLoadError.
  ///
  /// In id, this message translates to:
  /// **'Riwayat pemeriksaan gagal dimuat dari penyimpanan lokal.'**
  String get historyLoadError;

  /// No description provided for @historySaveFailedSnack.
  ///
  /// In id, this message translates to:
  /// **'Hasil tampil, tetapi gagal disimpan ke riwayat lokal.'**
  String get historySaveFailedSnack;

  /// No description provided for @historyDeleteOneButton.
  ///
  /// In id, this message translates to:
  /// **'Hapus riwayat'**
  String get historyDeleteOneButton;

  /// No description provided for @historyDeleteOneSemantic.
  ///
  /// In id, this message translates to:
  /// **'Hapus riwayat ini'**
  String get historyDeleteOneSemantic;

  /// No description provided for @historyDeleteOneDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus riwayat scan ini?'**
  String get historyDeleteOneDialogTitle;

  /// No description provided for @historyDeleteOneDialogBody.
  ///
  /// In id, this message translates to:
  /// **'Foto dan hasil pemeriksaan untuk {className} akan dihapus permanen dari ponsel.'**
  String historyDeleteOneDialogBody(String className);

  /// No description provided for @historyDeleteOneConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get historyDeleteOneConfirm;

  /// No description provided for @historyDeleteAllDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus semua riwayat scan?'**
  String get historyDeleteAllDialogTitle;

  /// No description provided for @historyDeleteAllDialogBody.
  ///
  /// In id, this message translates to:
  /// **'Semua {count} riwayat beserta foto dan thumbnail tersimpan akan dihapus permanen.'**
  String historyDeleteAllDialogBody(int count);

  /// No description provided for @historyDeleteAllConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus semua'**
  String get historyDeleteAllConfirm;

  /// No description provided for @historyDeleteCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get historyDeleteCancel;

  /// No description provided for @historyDeletedOneSnack.
  ///
  /// In id, this message translates to:
  /// **'Satu riwayat berhasil dihapus.'**
  String get historyDeletedOneSnack;

  /// No description provided for @historyDeletedAllSnack.
  ///
  /// In id, this message translates to:
  /// **'Semua riwayat berhasil dihapus.'**
  String get historyDeletedAllSnack;

  /// No description provided for @historyDeleteFailedSnack.
  ///
  /// In id, this message translates to:
  /// **'Riwayat gagal dihapus. Coba lagi.'**
  String get historyDeleteFailedSnack;

  /// No description provided for @historyDetailTitle.
  ///
  /// In id, this message translates to:
  /// **'Detail riwayat'**
  String get historyDetailTitle;

  /// No description provided for @historyDetailBackSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke riwayat'**
  String get historyDetailBackSemantic;

  /// No description provided for @historyDetailNotFoundTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat tidak ditemukan'**
  String get historyDetailNotFoundTitle;

  /// No description provided for @historyDetailNotFoundBody.
  ///
  /// In id, this message translates to:
  /// **'Entri riwayat ini mungkin sudah dihapus dari penyimpanan lokal.'**
  String get historyDetailNotFoundBody;

  /// No description provided for @historyDetailImageMissing.
  ///
  /// In id, this message translates to:
  /// **'Berkas foto tidak ditemukan di penyimpanan lokal.'**
  String get historyDetailImageMissing;

  /// No description provided for @photoTipsTitle.
  ///
  /// In id, this message translates to:
  /// **'Tips memotret daun tomat'**
  String get photoTipsTitle;

  /// No description provided for @photoTipsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Ikuti empat langkah ini agar hasil pemeriksaan lebih tepat.'**
  String get photoTipsSubtitle;

  /// No description provided for @photoTipsCloseSemantic.
  ///
  /// In id, this message translates to:
  /// **'Tutup tips foto'**
  String get photoTipsCloseSemantic;

  /// No description provided for @photoTipsDoneButton.
  ///
  /// In id, this message translates to:
  /// **'Mengerti'**
  String get photoTipsDoneButton;

  /// No description provided for @photoTipFrameTitle.
  ///
  /// In id, this message translates to:
  /// **'Satu daun penuh di bingkai'**
  String get photoTipFrameTitle;

  /// No description provided for @photoTipFrameBody.
  ///
  /// In id, this message translates to:
  /// **'Arahkan kamera ke satu daun tomat sampai mengisi sebagian besar bingkai panduan.'**
  String get photoTipFrameBody;

  /// No description provided for @photoTipDistanceTitle.
  ///
  /// In id, this message translates to:
  /// **'Jarak sekitar 20 sampai 30 cm'**
  String get photoTipDistanceTitle;

  /// No description provided for @photoTipDistanceBody.
  ///
  /// In id, this message translates to:
  /// **'Dekatkan kamera secukupnya supaya bercak dan warna daun terlihat jelas.'**
  String get photoTipDistanceBody;

  /// No description provided for @photoTipLightTitle.
  ///
  /// In id, this message translates to:
  /// **'Cahaya cukup, jangan lawan matahari'**
  String get photoTipLightTitle;

  /// No description provided for @photoTipLightBody.
  ///
  /// In id, this message translates to:
  /// **'Ambil foto di tempat terang dengan sumber cahaya di belakang atau samping Anda.'**
  String get photoTipLightBody;

  /// No description provided for @photoTipSteadyTitle.
  ///
  /// In id, this message translates to:
  /// **'Tahan tangan agar tidak blur'**
  String get photoTipSteadyTitle;

  /// No description provided for @photoTipSteadyBody.
  ///
  /// In id, this message translates to:
  /// **'Tunggu kamera fokus sejenak lalu tekan tombol ambil foto.'**
  String get photoTipSteadyBody;

  /// No description provided for @onboardingProgressSemantic.
  ///
  /// In id, this message translates to:
  /// **'Langkah {step} dari {total}'**
  String onboardingProgressSemantic(int step, int total);

  /// No description provided for @onboardingSlide1TitleBefore.
  ///
  /// In id, this message translates to:
  /// **'Periksa daun '**
  String get onboardingSlide1TitleBefore;

  /// No description provided for @onboardingSlide1TitleAfter.
  ///
  /// In id, this message translates to:
  /// **'tomat tanpa internet'**
  String get onboardingSlide1TitleAfter;

  /// No description provided for @onboardingSlide1Body.
  ///
  /// In id, this message translates to:
  /// **'Arahkan kamera ke daun tomat untuk mengenali gejala penyakit dan melihat langkah penanganan langsung di ponsel.'**
  String get onboardingSlide1Body;

  /// No description provided for @onboardingCalloutHealthy.
  ///
  /// In id, this message translates to:
  /// **'Sehat'**
  String get onboardingCalloutHealthy;

  /// No description provided for @onboardingCalloutEarlyBlight.
  ///
  /// In id, this message translates to:
  /// **'Bercak kering'**
  String get onboardingCalloutEarlyBlight;

  /// No description provided for @onboardingCalloutLateBlight.
  ///
  /// In id, this message translates to:
  /// **'Hawar daun'**
  String get onboardingCalloutLateBlight;

  /// No description provided for @onboardingSlide2TitleBefore.
  ///
  /// In id, this message translates to:
  /// **'Foto satu '**
  String get onboardingSlide2TitleBefore;

  /// No description provided for @onboardingSlide2TitleAfter.
  ///
  /// In id, this message translates to:
  /// **'daun dengan jelas'**
  String get onboardingSlide2TitleAfter;

  /// No description provided for @onboardingSlide2Body.
  ///
  /// In id, this message translates to:
  /// **'Isi bingkai dengan satu daun tomat pada jarak 20 sampai 30 cm, cari cahaya yang cukup, lalu tahan tangan sebentar.'**
  String get onboardingSlide2Body;

  /// No description provided for @onboardingSlide2RuleFrame.
  ///
  /// In id, this message translates to:
  /// **'Satu daun di bingkai'**
  String get onboardingSlide2RuleFrame;

  /// No description provided for @onboardingSlide2RuleDistance.
  ///
  /// In id, this message translates to:
  /// **'Jarak 20 sampai 30 cm'**
  String get onboardingSlide2RuleDistance;

  /// No description provided for @onboardingSlide2RuleLight.
  ///
  /// In id, this message translates to:
  /// **'Cahaya terang dan stabil'**
  String get onboardingSlide2RuleLight;

  /// No description provided for @onboardingSlide3TitleBefore.
  ///
  /// In id, this message translates to:
  /// **'Alat bantu '**
  String get onboardingSlide3TitleBefore;

  /// No description provided for @onboardingSlide3TitleAfter.
  ///
  /// In id, this message translates to:
  /// **'pengenalan awal'**
  String get onboardingSlide3TitleAfter;

  /// No description provided for @onboardingSlide3Body.
  ///
  /// In id, this message translates to:
  /// **'Hasil deteksi membantu Anda mengenali gejala lebih cepat, bukan diagnosis pasti atau pengganti saran penyuluh pertanian.'**
  String get onboardingSlide3Body;

  /// No description provided for @onboardingDisclaimerCardTitle.
  ///
  /// In id, this message translates to:
  /// **'Perlu diingat'**
  String get onboardingDisclaimerCardTitle;

  /// No description provided for @onboardingDisclaimerCardBody.
  ///
  /// In id, this message translates to:
  /// **'Jika gejala menyebar cepat atau hasil tetap kurang yakin, periksa bersama penyuluh atau petugas pertanian setempat.'**
  String get onboardingDisclaimerCardBody;

  /// No description provided for @onboardingBackSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke langkah sebelumnya'**
  String get onboardingBackSemantic;

  /// No description provided for @onboardingNextButton.
  ///
  /// In id, this message translates to:
  /// **'Lanjut'**
  String get onboardingNextButton;

  /// No description provided for @onboardingStartButton.
  ///
  /// In id, this message translates to:
  /// **'Mulai'**
  String get onboardingStartButton;

  /// No description provided for @onboardingStartSemantic.
  ///
  /// In id, this message translates to:
  /// **'Mulai memindai daun tomat, geser ke kanan atau ketuk tombol ini'**
  String get onboardingStartSemantic;

  /// No description provided for @onboardingScrollHint.
  ///
  /// In id, this message translates to:
  /// **'Gulir ke bawah'**
  String get onboardingScrollHint;

  /// No description provided for @feedbackSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Koreksi hasil'**
  String get feedbackSheetTitle;

  /// No description provided for @feedbackSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih kondisi daun yang benar menurut pengamatan Anda untuk membantu perbaikan model.'**
  String get feedbackSheetSubtitle;

  /// No description provided for @feedbackCloseSemantic.
  ///
  /// In id, this message translates to:
  /// **'Tutup lembar koreksi'**
  String get feedbackCloseSemantic;

  /// No description provided for @feedbackLabelNotTomato.
  ///
  /// In id, this message translates to:
  /// **'Bukan daun tomat'**
  String get feedbackLabelNotTomato;

  /// No description provided for @feedbackLabelUnknown.
  ///
  /// In id, this message translates to:
  /// **'Tidak tahu'**
  String get feedbackLabelUnknown;

  /// No description provided for @feedbackLabelValidationError.
  ///
  /// In id, this message translates to:
  /// **'Pilih salah satu label terlebih dahulu.'**
  String get feedbackLabelValidationError;

  /// No description provided for @feedbackNoteLabel.
  ///
  /// In id, this message translates to:
  /// **'Catatan tambahan (opsional)'**
  String get feedbackNoteLabel;

  /// No description provided for @feedbackNoteHint.
  ///
  /// In id, this message translates to:
  /// **'Misalnya kondisi cahaya, gejala lain, atau jenis tanaman.'**
  String get feedbackNoteHint;

  /// No description provided for @feedbackSubmitButton.
  ///
  /// In id, this message translates to:
  /// **'Simpan koreksi'**
  String get feedbackSubmitButton;

  /// No description provided for @feedbackSavedSnack.
  ///
  /// In id, this message translates to:
  /// **'Koreksi tersimpan di ponsel.'**
  String get feedbackSavedSnack;

  /// No description provided for @feedbackSaveError.
  ///
  /// In id, this message translates to:
  /// **'Koreksi gagal disimpan. Coba lagi.'**
  String get feedbackSaveError;

  /// No description provided for @exportTitle.
  ///
  /// In id, this message translates to:
  /// **'Ekspor koreksi'**
  String get exportTitle;

  /// No description provided for @exportBackSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke riwayat'**
  String get exportBackSemantic;

  /// No description provided for @exportSummaryTitle.
  ///
  /// In id, this message translates to:
  /// **'{count} data koreksi siap diekspor'**
  String exportSummaryTitle(int count);

  /// No description provided for @exportSummaryBody.
  ///
  /// In id, this message translates to:
  /// **'Berkas ZIP berisi file feedback.json beserta foto daun yang sudah dikoreksi. Aplikasi tidak menyertakan identitas atau lokasi.'**
  String get exportSummaryBody;

  /// No description provided for @exportEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada data koreksi'**
  String get exportEmptyTitle;

  /// No description provided for @exportEmptyBody.
  ///
  /// In id, this message translates to:
  /// **'Beri koreksi lewat tombol Hasil salah pada hasil pemeriksaan atau detail riwayat sebelum mengekspor ZIP.'**
  String get exportEmptyBody;

  /// No description provided for @exportCreateButton.
  ///
  /// In id, this message translates to:
  /// **'Buat ZIP dan bagikan'**
  String get exportCreateButton;

  /// No description provided for @exportShareAgainButton.
  ///
  /// In id, this message translates to:
  /// **'Bagikan ulang'**
  String get exportShareAgainButton;

  /// No description provided for @exportCreatingLabel.
  ///
  /// In id, this message translates to:
  /// **'Membuat berkas ZIP...'**
  String get exportCreatingLabel;

  /// No description provided for @exportReadyTitle.
  ///
  /// In id, this message translates to:
  /// **'Berkas ZIP siap dibagikan'**
  String get exportReadyTitle;

  /// No description provided for @exportReadyFileInfo.
  ///
  /// In id, this message translates to:
  /// **'{fileName} ({size})'**
  String exportReadyFileInfo(String fileName, String size);

  /// No description provided for @exportErrorTitle.
  ///
  /// In id, this message translates to:
  /// **'Gagal membuat atau membagikan ZIP'**
  String get exportErrorTitle;

  /// No description provided for @exportShareSubject.
  ///
  /// In id, this message translates to:
  /// **'Data koreksi daun tomat tomasick'**
  String get exportShareSubject;

  /// No description provided for @exportShareText.
  ///
  /// In id, this message translates to:
  /// **'Lampiran berisi {count} data koreksi dan foto untuk evaluasi model tomasick.'**
  String exportShareText(int count);

  /// No description provided for @exportShareFailed.
  ///
  /// In id, this message translates to:
  /// **'Jendela bagikan tidak dapat dibuka. Berkas ZIP tersimpan di perangkat.'**
  String get exportShareFailed;

  /// No description provided for @aboutTitle.
  ///
  /// In id, this message translates to:
  /// **'Tentang aplikasi'**
  String get aboutTitle;

  /// No description provided for @aboutBackSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali'**
  String get aboutBackSemantic;

  /// No description provided for @aboutTagline.
  ///
  /// In id, this message translates to:
  /// **'Deteksi penyakit daun tomat offline langsung di perangkat.'**
  String get aboutTagline;

  /// No description provided for @aboutAppVersionLabel.
  ///
  /// In id, this message translates to:
  /// **'Versi aplikasi'**
  String get aboutAppVersionLabel;

  /// No description provided for @aboutModelVersionLabel.
  ///
  /// In id, this message translates to:
  /// **'Versi model'**
  String get aboutModelVersionLabel;

  /// No description provided for @aboutOfflineModeLabel.
  ///
  /// In id, this message translates to:
  /// **'Mode kerja'**
  String get aboutOfflineModeLabel;

  /// No description provided for @aboutOfflineModeValue.
  ///
  /// In id, this message translates to:
  /// **'Offline penuh untuk scan; cuaca opsional saat online'**
  String get aboutOfflineModeValue;

  /// No description provided for @aboutWeatherPrivacyLabel.
  ///
  /// In id, this message translates to:
  /// **'Privasi cuaca'**
  String get aboutWeatherPrivacyLabel;

  /// No description provided for @aboutWeatherPrivacyValue.
  ///
  /// In id, this message translates to:
  /// **'Hanya lokasi kasar (~1 km) atau kota pilihan yang dikirim ke Open-Meteo.'**
  String get aboutWeatherPrivacyValue;

  /// No description provided for @aboutDisclaimerTitle.
  ///
  /// In id, this message translates to:
  /// **'Alat bantu pengenalan awal'**
  String get aboutDisclaimerTitle;

  /// No description provided for @aboutDisclaimerBody.
  ///
  /// In id, this message translates to:
  /// **'tomasick membantu mengenali gejala daun tomat lebih cepat, bukan diagnosis pasti atau pengganti saran penyuluh pertanian setempat.'**
  String get aboutDisclaimerBody;

  /// No description provided for @aboutModelSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Model dan dataset'**
  String get aboutModelSectionTitle;

  /// No description provided for @aboutModelArchitecture.
  ///
  /// In id, this message translates to:
  /// **'Arsitektur model: Ultralytics YOLO26n (LiteRT w8a32, end2end, 10 kelas daun tomat)'**
  String get aboutModelArchitecture;

  /// No description provided for @aboutDatasetRoboflow.
  ///
  /// In id, this message translates to:
  /// **'Sumber awal Roboflow: tomato-leaf-diseases-0n4pp/tomato-n9beu (v4)'**
  String get aboutDatasetRoboflow;

  /// No description provided for @aboutDatasetMerged.
  ///
  /// In id, this message translates to:
  /// **'Dataset latih gabungan: 17.936 gambar unik dari sumber terbuka Kaggle dan PlantDoc'**
  String get aboutDatasetMerged;

  /// No description provided for @aboutCreatorSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Pembuat aplikasi'**
  String get aboutCreatorSectionTitle;

  /// No description provided for @aboutCreatorNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama'**
  String get aboutCreatorNameLabel;

  /// No description provided for @aboutCreatorNameValue.
  ///
  /// In id, this message translates to:
  /// **'Raihan Shandi Adrida Meilano'**
  String get aboutCreatorNameValue;

  /// No description provided for @aboutCreatorNimLabel.
  ///
  /// In id, this message translates to:
  /// **'NIM'**
  String get aboutCreatorNimLabel;

  /// No description provided for @aboutCreatorNimValue.
  ///
  /// In id, this message translates to:
  /// **'241011401315'**
  String get aboutCreatorNimValue;

  /// No description provided for @aboutCreatorClassLabel.
  ///
  /// In id, this message translates to:
  /// **'Kelas'**
  String get aboutCreatorClassLabel;

  /// No description provided for @aboutCreatorClassValue.
  ///
  /// In id, this message translates to:
  /// **'05TPLP023'**
  String get aboutCreatorClassValue;

  /// No description provided for @introSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Deteksi daun tomat offline'**
  String get introSubtitle;

  /// No description provided for @locationChipNone.
  ///
  /// In id, this message translates to:
  /// **'Tambah lokasi'**
  String get locationChipNone;

  /// No description provided for @locationChipValue.
  ///
  /// In id, this message translates to:
  /// **'Lokasi: {name}'**
  String locationChipValue(String name);

  /// No description provided for @locationFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get locationFilterAll;

  /// No description provided for @locationFilterNone.
  ///
  /// In id, this message translates to:
  /// **'Tanpa lokasi'**
  String get locationFilterNone;

  /// No description provided for @locationSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih lokasi tanaman'**
  String get locationSheetTitle;

  /// No description provided for @locationSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Tandai bedeng, pot, atau area kebun agar mudah dipantau.'**
  String get locationSheetSubtitle;

  /// No description provided for @locationCreateLabel.
  ///
  /// In id, this message translates to:
  /// **'Buat lokasi baru'**
  String get locationCreateLabel;

  /// No description provided for @locationCreateHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Bedeng A atau Pot 1'**
  String get locationCreateHint;

  /// No description provided for @locationCreateButton.
  ///
  /// In id, this message translates to:
  /// **'Tambah'**
  String get locationCreateButton;

  /// No description provided for @locationRenameTooltip.
  ///
  /// In id, this message translates to:
  /// **'Ubah nama lokasi'**
  String get locationRenameTooltip;

  /// No description provided for @locationDeleteTooltip.
  ///
  /// In id, this message translates to:
  /// **'Hapus lokasi'**
  String get locationDeleteTooltip;

  /// No description provided for @locationRenameTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah nama lokasi'**
  String get locationRenameTitle;

  /// No description provided for @locationRenameConfirm.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get locationRenameConfirm;

  /// No description provided for @locationDeleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus lokasi ini?'**
  String get locationDeleteTitle;

  /// No description provided for @locationDeleteBody.
  ///
  /// In id, this message translates to:
  /// **'Lokasi {name} akan dihapus. Riwayat scan tetap ada dan berubah menjadi Tanpa lokasi.'**
  String locationDeleteBody(String name);

  /// No description provided for @locationDeleteConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get locationDeleteConfirm;

  /// No description provided for @locationEmptyValidation.
  ///
  /// In id, this message translates to:
  /// **'Nama lokasi tidak boleh kosong.'**
  String get locationEmptyValidation;

  /// No description provided for @locationTooLongValidation.
  ///
  /// In id, this message translates to:
  /// **'Nama lokasi maksimal 40 karakter.'**
  String get locationTooLongValidation;

  /// No description provided for @locationDuplicateValidation.
  ///
  /// In id, this message translates to:
  /// **'Nama lokasi sudah dipakai.'**
  String get locationDuplicateValidation;

  /// No description provided for @locationSavedSnack.
  ///
  /// In id, this message translates to:
  /// **'Lokasi diperbarui.'**
  String get locationSavedSnack;

  /// No description provided for @locationSaveErrorSnack.
  ///
  /// In id, this message translates to:
  /// **'Lokasi gagal disimpan. Coba lagi.'**
  String get locationSaveErrorSnack;

  /// No description provided for @locationCloseSemantic.
  ///
  /// In id, this message translates to:
  /// **'Tutup pilihan lokasi'**
  String get locationCloseSemantic;

  /// No description provided for @dashboardTitle.
  ///
  /// In id, this message translates to:
  /// **'Beranda'**
  String get dashboardTitle;

  /// No description provided for @dashboardSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan kondisi daun tomat Anda.'**
  String get dashboardSubtitle;

  /// No description provided for @dashboardEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada scan'**
  String get dashboardEmptyTitle;

  /// No description provided for @dashboardEmptyBody.
  ///
  /// In id, this message translates to:
  /// **'Coba foto daun pertamamu untuk memantau kesehatan tanaman di kebun.'**
  String get dashboardEmptyBody;

  /// No description provided for @dashboardEmptyScanButton.
  ///
  /// In id, this message translates to:
  /// **'Scan daun sekarang'**
  String get dashboardEmptyScanButton;

  /// No description provided for @dashboardLocationEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada scan di lokasi ini'**
  String get dashboardLocationEmptyTitle;

  /// No description provided for @dashboardLocationEmptyBody.
  ///
  /// In id, this message translates to:
  /// **'Pilih lokasi lain atau mulai scan baru untuk area ini.'**
  String get dashboardLocationEmptyBody;

  /// No description provided for @dashboardShowAllLocations.
  ///
  /// In id, this message translates to:
  /// **'Lihat semua lokasi'**
  String get dashboardShowAllLocations;

  /// No description provided for @dashboardHealthTitle.
  ///
  /// In id, this message translates to:
  /// **'Kesehatan tanaman'**
  String get dashboardHealthTitle;

  /// No description provided for @dashboardHealthSummary.
  ///
  /// In id, this message translates to:
  /// **'{healthy} sehat, {sick} perlu dicek dari {total} scan'**
  String dashboardHealthSummary(int healthy, int sick, int total);

  /// No description provided for @dashboardHealthHealthyLabel.
  ///
  /// In id, this message translates to:
  /// **'Sehat'**
  String get dashboardHealthHealthyLabel;

  /// No description provided for @dashboardHealthSickLabel.
  ///
  /// In id, this message translates to:
  /// **'Perlu dicek'**
  String get dashboardHealthSickLabel;

  /// No description provided for @dashboardHealthTotalLabel.
  ///
  /// In id, this message translates to:
  /// **'{count} scan'**
  String dashboardHealthTotalLabel(int count);

  /// No description provided for @dashboardHealthDonutSemantic.
  ///
  /// In id, this message translates to:
  /// **'{percent} persen scan menunjukkan daun sehat'**
  String dashboardHealthDonutSemantic(int percent);

  /// No description provided for @dashboardLatestTitle.
  ///
  /// In id, this message translates to:
  /// **'Scan terakhir'**
  String get dashboardLatestTitle;

  /// No description provided for @dashboardLatestTreatButton.
  ///
  /// In id, this message translates to:
  /// **'Lihat penanganan'**
  String get dashboardLatestTreatButton;

  /// No description provided for @dashboardLatestCareButton.
  ///
  /// In id, this message translates to:
  /// **'Tips perawatan'**
  String get dashboardLatestCareButton;

  /// No description provided for @dashboardLatestOpenSemantic.
  ///
  /// In id, this message translates to:
  /// **'Buka detail scan terakhir'**
  String get dashboardLatestOpenSemantic;

  /// No description provided for @dashboardAttentionTitle.
  ///
  /// In id, this message translates to:
  /// **'Perlu perhatian'**
  String get dashboardAttentionTitle;

  /// No description provided for @dashboardAttentionSeeAll.
  ///
  /// In id, this message translates to:
  /// **'Lihat semua'**
  String get dashboardAttentionSeeAll;

  /// No description provided for @dashboardAttentionEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada yang perlu ditangani'**
  String get dashboardAttentionEmptyTitle;

  /// No description provided for @dashboardAttentionEmptyBody.
  ///
  /// In id, this message translates to:
  /// **'Belum ada gejala berat yang menunggu tindak lanjut.'**
  String get dashboardAttentionEmptyBody;

  /// No description provided for @dashboardMarkHandledButton.
  ///
  /// In id, this message translates to:
  /// **'Tandai ditangani'**
  String get dashboardMarkHandledButton;

  /// No description provided for @dashboardRescanButton.
  ///
  /// In id, this message translates to:
  /// **'Scan ulang'**
  String get dashboardRescanButton;

  /// No description provided for @dashboardMarkedHandledSnack.
  ///
  /// In id, this message translates to:
  /// **'Scan ditandai sudah ditangani.'**
  String get dashboardMarkedHandledSnack;

  /// No description provided for @dashboardUndoButton.
  ///
  /// In id, this message translates to:
  /// **'Batalkan'**
  String get dashboardUndoButton;

  /// No description provided for @dashboardHandledActionError.
  ///
  /// In id, this message translates to:
  /// **'Status penanganan gagal diperbarui.'**
  String get dashboardHandledActionError;

  /// No description provided for @dashboardTrendTitle.
  ///
  /// In id, this message translates to:
  /// **'Tren 7 hari'**
  String get dashboardTrendTitle;

  /// No description provided for @dashboardTrendSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Jumlah scan harian di zona waktu perangkat.'**
  String get dashboardTrendSubtitle;

  /// No description provided for @dashboardTrendSemantic.
  ///
  /// In id, this message translates to:
  /// **'Grafik tren 7 hari: {healthy} scan sehat dan {sick} scan perlu dicek.'**
  String dashboardTrendSemantic(int healthy, int sick);

  /// No description provided for @dashboardTopDiseasesTitle.
  ///
  /// In id, this message translates to:
  /// **'Penyakit paling sering'**
  String get dashboardTopDiseasesTitle;

  /// No description provided for @dashboardTopDiseasesCount.
  ///
  /// In id, this message translates to:
  /// **'{count} kali'**
  String dashboardTopDiseasesCount(int count);

  /// No description provided for @dashboardDailyTipTitle.
  ///
  /// In id, this message translates to:
  /// **'Tips hari ini'**
  String get dashboardDailyTipTitle;

  /// No description provided for @dashboardTipCategoryPhoto.
  ///
  /// In id, this message translates to:
  /// **'Tips foto'**
  String get dashboardTipCategoryPhoto;

  /// No description provided for @dashboardTipCategoryCare.
  ///
  /// In id, this message translates to:
  /// **'Tips perawatan'**
  String get dashboardTipCategoryCare;

  /// No description provided for @dashboardQuickActionsTitle.
  ///
  /// In id, this message translates to:
  /// **'Aksi cepat'**
  String get dashboardQuickActionsTitle;

  /// No description provided for @dashboardQuickScanButton.
  ///
  /// In id, this message translates to:
  /// **'Scan'**
  String get dashboardQuickScanButton;

  /// No description provided for @dashboardQuickGalleryButton.
  ///
  /// In id, this message translates to:
  /// **'Galeri'**
  String get dashboardQuickGalleryButton;

  /// No description provided for @historyFilterNeedsAttention.
  ///
  /// In id, this message translates to:
  /// **'Perlu ditangani'**
  String get historyFilterNeedsAttention;

  /// No description provided for @historyFilterEmptyAttentionTitle.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada yang perlu ditangani'**
  String get historyFilterEmptyAttentionTitle;

  /// No description provided for @historyFilterEmptyLocationTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada riwayat untuk filter ini'**
  String get historyFilterEmptyLocationTitle;

  /// No description provided for @historyHandledBadge.
  ///
  /// In id, this message translates to:
  /// **'Sudah ditangani · {date}'**
  String historyHandledBadge(String date);

  /// No description provided for @historyMarkHandledButton.
  ///
  /// In id, this message translates to:
  /// **'Tandai sudah ditangani'**
  String get historyMarkHandledButton;

  /// No description provided for @historyUnmarkHandledButton.
  ///
  /// In id, this message translates to:
  /// **'Batalkan tanda ditangani'**
  String get historyUnmarkHandledButton;

  /// No description provided for @historyUnmarkedHandledSnack.
  ///
  /// In id, this message translates to:
  /// **'Tanda ditangani dibatalkan.'**
  String get historyUnmarkedHandledSnack;

  /// No description provided for @reminderCardTitle.
  ///
  /// In id, this message translates to:
  /// **'Ingatkan cek ulang dalam'**
  String get reminderCardTitle;

  /// No description provided for @reminderDayOption.
  ///
  /// In id, this message translates to:
  /// **'{days} hari'**
  String reminderDayOption(int days);

  /// No description provided for @reminderScheduleButton.
  ///
  /// In id, this message translates to:
  /// **'Pasang pengingat'**
  String get reminderScheduleButton;

  /// No description provided for @reminderScheduledTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat dipasang untuk {days} hari lagi'**
  String reminderScheduledTitle(int days);

  /// No description provided for @reminderActiveTitle.
  ///
  /// In id, this message translates to:
  /// **'Pengingat cek ulang aktif'**
  String get reminderActiveTitle;

  /// No description provided for @reminderCancelButton.
  ///
  /// In id, this message translates to:
  /// **'Batalkan'**
  String get reminderCancelButton;

  /// No description provided for @reminderPermissionDisabled.
  ///
  /// In id, this message translates to:
  /// **'Notifikasi mati.'**
  String get reminderPermissionDisabled;

  /// No description provided for @reminderOpenSettings.
  ///
  /// In id, this message translates to:
  /// **'Buka pengaturan'**
  String get reminderOpenSettings;

  /// No description provided for @reminderNotificationTitle.
  ///
  /// In id, this message translates to:
  /// **'Waktunya cek ulang daun tomat'**
  String get reminderNotificationTitle;

  /// No description provided for @reminderNotificationBody.
  ///
  /// In id, this message translates to:
  /// **'Periksa kembali gejala {diseaseName} pada tanamanmu.'**
  String reminderNotificationBody(String diseaseName);

  /// No description provided for @reminderScheduleError.
  ///
  /// In id, this message translates to:
  /// **'Gagal memasang pengingat.'**
  String get reminderScheduleError;

  /// No description provided for @weatherAttribution.
  ///
  /// In id, this message translates to:
  /// **'Weather data by Open-Meteo.com'**
  String get weatherAttribution;

  /// No description provided for @weatherForecastBadge.
  ///
  /// In id, this message translates to:
  /// **'Perkiraan'**
  String get weatherForecastBadge;

  /// No description provided for @weatherCardTitle.
  ///
  /// In id, this message translates to:
  /// **'Risiko cuaca'**
  String get weatherCardTitle;

  /// No description provided for @weatherSetupTitle.
  ///
  /// In id, this message translates to:
  /// **'Lihat risiko cuaca di tempatmu'**
  String get weatherSetupTitle;

  /// No description provided for @weatherSetupSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Pantau kelembapan dan hujan 3 hari ke depan tanpa lokasi presisi.'**
  String get weatherSetupSubtitle;

  /// No description provided for @weatherAutoDetectButton.
  ///
  /// In id, this message translates to:
  /// **'Deteksi lokasi'**
  String get weatherAutoDetectButton;

  /// No description provided for @weatherManualCityButton.
  ///
  /// In id, this message translates to:
  /// **'Pilih kota'**
  String get weatherManualCityButton;

  /// No description provided for @weatherAutoLocationLabel.
  ///
  /// In id, this message translates to:
  /// **'Lokasi saat ini'**
  String get weatherAutoLocationLabel;

  /// No description provided for @weatherChangeLocationButton.
  ///
  /// In id, this message translates to:
  /// **'Ganti'**
  String get weatherChangeLocationButton;

  /// No description provided for @weatherRiskLow.
  ///
  /// In id, this message translates to:
  /// **'Rendah'**
  String get weatherRiskLow;

  /// No description provided for @weatherRiskMedium.
  ///
  /// In id, this message translates to:
  /// **'Sedang'**
  String get weatherRiskMedium;

  /// No description provided for @weatherRiskHigh.
  ///
  /// In id, this message translates to:
  /// **'Tinggi'**
  String get weatherRiskHigh;

  /// No description provided for @weatherReasonHigh.
  ///
  /// In id, this message translates to:
  /// **'Kelembapan tinggi dan hujan berturut-turut mendukung perkembangan jamur daun.'**
  String get weatherReasonHigh;

  /// No description provided for @weatherReasonMediumBoth.
  ///
  /// In id, this message translates to:
  /// **'Kelembapan cukup tinggi disertai hujan meningkatkan peluang infeksi ringan sampai sedang.'**
  String get weatherReasonMediumBoth;

  /// No description provided for @weatherReasonMediumHumidity.
  ///
  /// In id, this message translates to:
  /// **'Kelembapan udara cukup tinggi dalam beberapa hari ke depan.'**
  String get weatherReasonMediumHumidity;

  /// No description provided for @weatherReasonMediumRain.
  ///
  /// In id, this message translates to:
  /// **'Hujan beberapa hari ke depan dapat memicu percikan spora pada daun.'**
  String get weatherReasonMediumRain;

  /// No description provided for @weatherReasonLow.
  ///
  /// In id, this message translates to:
  /// **'Kondisi 3 hari ke depan cenderung stabil dan tidak terlalu lembap.'**
  String get weatherReasonLow;

  /// No description provided for @weatherMetricsSummary.
  ///
  /// In id, this message translates to:
  /// **'Kelembapan maks {humidity}% · {rainDays} hari hujan'**
  String weatherMetricsSummary(int humidity, int rainDays);

  /// No description provided for @weatherRelatedDiseasesLabel.
  ///
  /// In id, this message translates to:
  /// **'Waspadai:'**
  String get weatherRelatedDiseasesLabel;

  /// No description provided for @weatherStaleUpdatedHours.
  ///
  /// In id, this message translates to:
  /// **'Diperbarui {hours} jam lalu'**
  String weatherStaleUpdatedHours(int hours);

  /// No description provided for @weatherStaleUpdatedRecent.
  ///
  /// In id, this message translates to:
  /// **'Diperbarui kurang dari 1 jam lalu'**
  String get weatherStaleUpdatedRecent;

  /// No description provided for @weatherSheetTitle.
  ///
  /// In id, this message translates to:
  /// **'Lokasi cuaca'**
  String get weatherSheetTitle;

  /// No description provided for @weatherSheetSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Deteksi posisi kasar atau cari nama kota. Kamu bisa berganti kapan saja.'**
  String get weatherSheetSubtitle;

  /// No description provided for @weatherAutoSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Deteksi otomatis (lokasi kasar)'**
  String get weatherAutoSectionTitle;

  /// No description provided for @weatherAutoSectionBody.
  ///
  /// In id, this message translates to:
  /// **'Memakai perkiraan lokasi (~1 km) tanpa GPS presisi.'**
  String get weatherAutoSectionBody;

  /// No description provided for @weatherAutoNowButton.
  ///
  /// In id, this message translates to:
  /// **'Gunakan lokasi otomatis'**
  String get weatherAutoNowButton;

  /// No description provided for @weatherManualSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih kota manual'**
  String get weatherManualSectionTitle;

  /// No description provided for @weatherManualSearchHint.
  ///
  /// In id, this message translates to:
  /// **'Cari kota atau kabupaten (mis. Bandung)'**
  String get weatherManualSearchHint;

  /// No description provided for @weatherManualSearchButton.
  ///
  /// In id, this message translates to:
  /// **'Cari'**
  String get weatherManualSearchButton;

  /// No description provided for @weatherManualEmptyResults.
  ///
  /// In id, this message translates to:
  /// **'Kota tidak ditemukan. Coba nama lain.'**
  String get weatherManualEmptyResults;

  /// No description provided for @weatherPermissionDenied.
  ///
  /// In id, this message translates to:
  /// **'Izin lokasi ditolak. Coba lagi atau pilih kota manual.'**
  String get weatherPermissionDenied;

  /// No description provided for @weatherPermissionPermanent.
  ///
  /// In id, this message translates to:
  /// **'Izin lokasi diblokir di pengaturan.'**
  String get weatherPermissionPermanent;

  /// No description provided for @weatherServiceDisabled.
  ///
  /// In id, this message translates to:
  /// **'Layanan lokasi perangkat belum aktif.'**
  String get weatherServiceDisabled;

  /// No description provided for @weatherLocationUnavailable.
  ///
  /// In id, this message translates to:
  /// **'Gagal mengambil perkiraan lokasi saat ini.'**
  String get weatherLocationUnavailable;

  /// No description provided for @weatherOpenAppSettings.
  ///
  /// In id, this message translates to:
  /// **'Buka pengaturan'**
  String get weatherOpenAppSettings;

  /// No description provided for @weatherOpenLocationSettings.
  ///
  /// In id, this message translates to:
  /// **'Aktifkan lokasi'**
  String get weatherOpenLocationSettings;

  /// No description provided for @dashboardHealthStatusGood.
  ///
  /// In id, this message translates to:
  /// **'Kondisi terjaga'**
  String get dashboardHealthStatusGood;

  /// No description provided for @dashboardHealthStatusWatch.
  ///
  /// In id, this message translates to:
  /// **'Perlu dipantau'**
  String get dashboardHealthStatusWatch;

  /// No description provided for @dashboardHealthDonutCenterHealthy.
  ///
  /// In id, this message translates to:
  /// **'Daun sehat'**
  String get dashboardHealthDonutCenterHealthy;

  /// No description provided for @dashboardHealthDonutCenterSick.
  ///
  /// In id, this message translates to:
  /// **'Perlu dicek'**
  String get dashboardHealthDonutCenterSick;

  /// No description provided for @dashboardBentoHealthySubtitle.
  ///
  /// In id, this message translates to:
  /// **'Hasil sehat'**
  String get dashboardBentoHealthySubtitle;

  /// No description provided for @dashboardBentoAttentionSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Risiko tinggi'**
  String get dashboardBentoAttentionSubtitle;

  /// No description provided for @dashboardTrendFilterAll.
  ///
  /// In id, this message translates to:
  /// **'Semua'**
  String get dashboardTrendFilterAll;

  /// No description provided for @dashboardTrendTooltipCount.
  ///
  /// In id, this message translates to:
  /// **'{count} scan'**
  String dashboardTrendTooltipCount(int count);

  /// No description provided for @dashboardTrendDayBreakdown.
  ///
  /// In id, this message translates to:
  /// **'{day}: {healthy} sehat, {sick} perlu dicek'**
  String dashboardTrendDayBreakdown(String day, int healthy, int sick);

  /// No description provided for @historyGalleryTitle.
  ///
  /// In id, this message translates to:
  /// **'Galeri foto scan'**
  String get historyGalleryTitle;

  /// No description provided for @historyGalleryPosition.
  ///
  /// In id, this message translates to:
  /// **'{current} / {total}'**
  String historyGalleryPosition(int current, int total);

  /// No description provided for @historyGalleryPrevSemantic.
  ///
  /// In id, this message translates to:
  /// **'Foto sebelumnya'**
  String get historyGalleryPrevSemantic;

  /// No description provided for @historyGalleryNextSemantic.
  ///
  /// In id, this message translates to:
  /// **'Foto berikutnya'**
  String get historyGalleryNextSemantic;

  /// No description provided for @historyGalleryOpenDetailSemantic.
  ///
  /// In id, this message translates to:
  /// **'Buka detail foto {className}'**
  String historyGalleryOpenDetailSemantic(String className);

  /// No description provided for @weatherDiseaseMoreSemantic.
  ///
  /// In id, this message translates to:
  /// **'Tampilkan penyakit lainnya'**
  String get weatherDiseaseMoreSemantic;

  /// No description provided for @weatherDiseaseLessSemantic.
  ///
  /// In id, this message translates to:
  /// **'Ringkas daftar penyakit'**
  String get weatherDiseaseLessSemantic;

  /// No description provided for @weatherDiseaseMoreLabel.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get weatherDiseaseMoreLabel;

  /// No description provided for @weatherDiseaseSymptomsLabel.
  ///
  /// In id, this message translates to:
  /// **'Gejala utama'**
  String get weatherDiseaseSymptomsLabel;

  /// No description provided for @weatherDiseaseSeeDetail.
  ///
  /// In id, this message translates to:
  /// **'Lihat detail'**
  String get weatherDiseaseSeeDetail;

  /// No description provided for @historyCalendarTitle.
  ///
  /// In id, this message translates to:
  /// **'Kalender scan'**
  String get historyCalendarTitle;

  /// No description provided for @historyCalendarToggleSemantic.
  ///
  /// In id, this message translates to:
  /// **'Buka kalender scan'**
  String get historyCalendarToggleSemantic;

  /// No description provided for @historyGalleryToggleSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali ke galeri foto'**
  String get historyGalleryToggleSemantic;

  /// No description provided for @historyCalendarPrevMonthSemantic.
  ///
  /// In id, this message translates to:
  /// **'Bulan sebelumnya'**
  String get historyCalendarPrevMonthSemantic;

  /// No description provided for @historyCalendarNextMonthSemantic.
  ///
  /// In id, this message translates to:
  /// **'Bulan berikutnya'**
  String get historyCalendarNextMonthSemantic;

  /// No description provided for @historyCalendarDaySemantic.
  ///
  /// In id, this message translates to:
  /// **'{date}, {count} scan'**
  String historyCalendarDaySemantic(String date, int count);

  /// No description provided for @historyFilterEmptyDateTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada riwayat pada {date}'**
  String historyFilterEmptyDateTitle(String date);

  /// No description provided for @aboutCreatorPhotoSemantic.
  ///
  /// In id, this message translates to:
  /// **'Foto pembuat aplikasi'**
  String get aboutCreatorPhotoSemantic;

  /// No description provided for @aboutClosePreviewSemantic.
  ///
  /// In id, this message translates to:
  /// **'Tutup pratinjau'**
  String get aboutClosePreviewSemantic;

  /// No description provided for @aboutEdaSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'EDA dan evaluasi model'**
  String get aboutEdaSectionTitle;

  /// No description provided for @aboutEdaPlotsHeading.
  ///
  /// In id, this message translates to:
  /// **'Grafik pelatihan dan evaluasi'**
  String get aboutEdaPlotsHeading;

  /// No description provided for @aboutEdaSplitHeading.
  ///
  /// In id, this message translates to:
  /// **'Komposisi split dataset'**
  String get aboutEdaSplitHeading;

  /// No description provided for @aboutEdaSourceHeading.
  ///
  /// In id, this message translates to:
  /// **'Sumber dataset'**
  String get aboutEdaSourceHeading;

  /// No description provided for @aboutEdaClassHeading.
  ///
  /// In id, this message translates to:
  /// **'Distribusi instance per kelas'**
  String get aboutEdaClassHeading;

  /// No description provided for @aboutEdaMetricsHeading.
  ///
  /// In id, this message translates to:
  /// **'Ringkasan metrik'**
  String get aboutEdaMetricsHeading;

  /// No description provided for @aboutEdaZoomSemantic.
  ///
  /// In id, this message translates to:
  /// **'Perbesar grafik {title}'**
  String aboutEdaZoomSemantic(String title);

  /// No description provided for @aboutEdaCloseZoomSemantic.
  ///
  /// In id, this message translates to:
  /// **'Tutup pratinjau grafik'**
  String get aboutEdaCloseZoomSemantic;

  /// No description provided for @aboutHyperparamsSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Hyperparameter'**
  String get aboutHyperparamsSectionTitle;

  /// No description provided for @aboutHyperparamsTrainingHeading.
  ///
  /// In id, this message translates to:
  /// **'Pelatihan'**
  String get aboutHyperparamsTrainingHeading;

  /// No description provided for @aboutHyperparamsAugmentHeading.
  ///
  /// In id, this message translates to:
  /// **'Augmentasi'**
  String get aboutHyperparamsAugmentHeading;

  /// No description provided for @aboutHyperparamsExportHeading.
  ///
  /// In id, this message translates to:
  /// **'Ekspor model'**
  String get aboutHyperparamsExportHeading;

  /// No description provided for @aboutKdSectionTitle.
  ///
  /// In id, this message translates to:
  /// **'Riset Knowledge Distillation'**
  String get aboutKdSectionTitle;

  /// No description provided for @aboutKdBaselinesHeading.
  ///
  /// In id, this message translates to:
  /// **'Baseline teacher dan pembanding'**
  String get aboutKdBaselinesHeading;

  /// No description provided for @aboutKdAblationHeading.
  ///
  /// In id, this message translates to:
  /// **'Ablasi GhostNet-1.0 (test · 10 epoch)'**
  String get aboutKdAblationHeading;

  /// No description provided for @aboutKdBackboneHeading.
  ///
  /// In id, this message translates to:
  /// **'Perbandingan lintas backbone (test · 8 epoch)'**
  String get aboutKdBackboneHeading;

  /// No description provided for @aboutKdFieldHeading.
  ///
  /// In id, this message translates to:
  /// **'Uji domain lapangan nyata (field_test · 43 gambar)'**
  String get aboutKdFieldHeading;

  /// No description provided for @aboutKdAdaptiveHeading.
  ///
  /// In id, this message translates to:
  /// **'Student adaptif E6 (7 base / 3 novel) dan LiteRT'**
  String get aboutKdAdaptiveHeading;

  /// No description provided for @aboutKdHyperparamsHeading.
  ///
  /// In id, this message translates to:
  /// **'Konfigurasi distilasi'**
  String get aboutKdHyperparamsHeading;

  /// No description provided for @aboutKdBestBadge.
  ///
  /// In id, this message translates to:
  /// **'Terbaik'**
  String get aboutKdBestBadge;

  /// No description provided for @aboutAdaptiveModelsTitle.
  ///
  /// In id, this message translates to:
  /// **'Model deteksi dan kelas tambahan'**
  String get aboutAdaptiveModelsTitle;

  /// No description provided for @aboutAdaptiveModelsSubtitle.
  ///
  /// In id, this message translates to:
  /// **'Ganti model aktif, pasang paket baru, atau kelola kelas buatan sendiri.'**
  String get aboutAdaptiveModelsSubtitle;

  /// No description provided for @aboutActiveModelLabel.
  ///
  /// In id, this message translates to:
  /// **'Model aktif: {name} (v{version})'**
  String aboutActiveModelLabel(String name, String version);

  /// No description provided for @modelSwitcherTitle.
  ///
  /// In id, this message translates to:
  /// **'Pilih model deteksi'**
  String get modelSwitcherTitle;

  /// No description provided for @modelSwitcherBackSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali dari daftar model'**
  String get modelSwitcherBackSemantic;

  /// No description provided for @modelSwitcherActiveBadge.
  ///
  /// In id, this message translates to:
  /// **'Dipakai sekarang'**
  String get modelSwitcherActiveBadge;

  /// No description provided for @modelSwitcherInstalledBadge.
  ///
  /// In id, this message translates to:
  /// **'Siap offline'**
  String get modelSwitcherInstalledBadge;

  /// No description provided for @modelSwitcherNotInstalledBadge.
  ///
  /// In id, this message translates to:
  /// **'Belum terpasang'**
  String get modelSwitcherNotInstalledBadge;

  /// No description provided for @modelSwitcherSupportsCustomBadge.
  ///
  /// In id, this message translates to:
  /// **'Mendukung kelas baru'**
  String get modelSwitcherSupportsCustomBadge;

  /// No description provided for @modelSwitcherYoloNotice.
  ///
  /// In id, this message translates to:
  /// **'YOLO26n tidak membawa kepala embedding, jadi saat model ini aktif hanya 10 kelas bawaan yang dipakai.'**
  String get modelSwitcherYoloNotice;

  /// No description provided for @modelSwitcherSwitchingBanner.
  ///
  /// In id, this message translates to:
  /// **'Memuat {name} di latar belakang. Kamera tetap memakai model sebelumnya sampai siap.'**
  String modelSwitcherSwitchingBanner(String name);

  /// No description provided for @modelSwitcherUseButton.
  ///
  /// In id, this message translates to:
  /// **'Pakai model ini'**
  String get modelSwitcherUseButton;

  /// No description provided for @modelSwitcherImportZipButton.
  ///
  /// In id, this message translates to:
  /// **'Muat paket .zip'**
  String get modelSwitcherImportZipButton;

  /// No description provided for @modelSwitcherDownloadUrlButton.
  ///
  /// In id, this message translates to:
  /// **'Unduh dari tautan'**
  String get modelSwitcherDownloadUrlButton;

  /// No description provided for @modelSwitcherOpenBankButton.
  ///
  /// In id, this message translates to:
  /// **'Kelola kelas tambahan'**
  String get modelSwitcherOpenBankButton;

  /// No description provided for @modelSwitcherZipDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Muat paket model .zip'**
  String get modelSwitcherZipDialogTitle;

  /// No description provided for @modelSwitcherZipPathHint.
  ///
  /// In id, this message translates to:
  /// **'/storage/emulated/0/Download/student_model.zip'**
  String get modelSwitcherZipPathHint;

  /// No description provided for @modelSwitcherUrlDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Unduh paket model dari URL'**
  String get modelSwitcherUrlDialogTitle;

  /// No description provided for @modelSwitcherUrlHint.
  ///
  /// In id, this message translates to:
  /// **'https://contoh.id/student_ghostnet.zip'**
  String get modelSwitcherUrlHint;

  /// No description provided for @modelSwitcherLoadSubmit.
  ///
  /// In id, this message translates to:
  /// **'Validasi dan pasang'**
  String get modelSwitcherLoadSubmit;

  /// No description provided for @modelSwitcherPathEmptyError.
  ///
  /// In id, this message translates to:
  /// **'Isi jalur atau URL paket model terlebih dahulu.'**
  String get modelSwitcherPathEmptyError;

  /// No description provided for @modelSwitcherFileNotFoundError.
  ///
  /// In id, this message translates to:
  /// **'Berkas .zip tidak ditemukan di jalur tersebut.'**
  String get modelSwitcherFileNotFoundError;

  /// No description provided for @modelSwitcherSuccessSnack.
  ///
  /// In id, this message translates to:
  /// **'Paket model terpasang setelah lulus cek checksum dan uji coba.'**
  String get modelSwitcherSuccessSnack;

  /// No description provided for @prototypeBankTitle.
  ///
  /// In id, this message translates to:
  /// **'Kelas daun tambahan'**
  String get prototypeBankTitle;

  /// No description provided for @prototypeBankBackSemantic.
  ///
  /// In id, this message translates to:
  /// **'Kembali dari daftar kelas tambahan'**
  String get prototypeBankBackSemantic;

  /// No description provided for @prototypeBankVersionLabel.
  ///
  /// In id, this message translates to:
  /// **'Versi bank: {modelId} (v{version})'**
  String prototypeBankVersionLabel(String modelId, String version);

  /// No description provided for @prototypeBankEmptyTitle.
  ///
  /// In id, this message translates to:
  /// **'Belum ada kelas buatan sendiri'**
  String get prototypeBankEmptyTitle;

  /// No description provided for @prototypeBankEmptyBody.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan gejala daun baru lewat 3 sampai 10 foto contoh tanpa melatih ulang model.'**
  String get prototypeBankEmptyBody;

  /// No description provided for @prototypeBankAddButton.
  ///
  /// In id, this message translates to:
  /// **'Tambah kelas baru'**
  String get prototypeBankAddButton;

  /// No description provided for @prototypeBankSampleCount.
  ///
  /// In id, this message translates to:
  /// **'{count} foto contoh'**
  String prototypeBankSampleCount(int count);

  /// No description provided for @prototypeBankNeedsRecaptureBadge.
  ///
  /// In id, this message translates to:
  /// **'Perlu foto ulang'**
  String get prototypeBankNeedsRecaptureBadge;

  /// No description provided for @prototypeBankRenameAction.
  ///
  /// In id, this message translates to:
  /// **'Ganti nama'**
  String get prototypeBankRenameAction;

  /// No description provided for @prototypeBankDeleteAction.
  ///
  /// In id, this message translates to:
  /// **'Hapus'**
  String get prototypeBankDeleteAction;

  /// No description provided for @prototypeBankDeleteTitle.
  ///
  /// In id, this message translates to:
  /// **'Hapus kelas tambahan?'**
  String get prototypeBankDeleteTitle;

  /// No description provided for @prototypeBankDeleteBody.
  ///
  /// In id, this message translates to:
  /// **'Kelas \"{name}\" akan dihapus dari perangkat tanpa mengubah kelas lain.'**
  String prototypeBankDeleteBody(String name);

  /// No description provided for @prototypeBankExportButton.
  ///
  /// In id, this message translates to:
  /// **'Ekspor JSON'**
  String get prototypeBankExportButton;

  /// No description provided for @prototypeBankImportButton.
  ///
  /// In id, this message translates to:
  /// **'Impor JSON'**
  String get prototypeBankImportButton;

  /// No description provided for @prototypeBankImportDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Tempel JSON bank prototype'**
  String get prototypeBankImportDialogTitle;

  /// No description provided for @prototypeBankImportHint.
  ///
  /// In id, this message translates to:
  /// **'Tempel teks JSON hasil ekspor di sini'**
  String get prototypeBankImportHint;

  /// No description provided for @prototypeBankRenameDialogTitle.
  ///
  /// In id, this message translates to:
  /// **'Ubah nama kelas'**
  String get prototypeBankRenameDialogTitle;

  /// No description provided for @addClassTitle.
  ///
  /// In id, this message translates to:
  /// **'Tambah kelas baru'**
  String get addClassTitle;

  /// No description provided for @addClassNameLabel.
  ///
  /// In id, this message translates to:
  /// **'Nama penyakit atau kondisi daun'**
  String get addClassNameLabel;

  /// No description provided for @addClassNameHint.
  ///
  /// In id, this message translates to:
  /// **'Contoh: Bercak abu-abu'**
  String get addClassNameHint;

  /// No description provided for @addClassNameError.
  ///
  /// In id, this message translates to:
  /// **'Isi nama kelas dulu sebelum menyimpan.'**
  String get addClassNameError;

  /// No description provided for @addClassPhotoRule.
  ///
  /// In id, this message translates to:
  /// **'Pilih 3 sampai 10 foto daun tomat ({count}/10 terpasang).'**
  String addClassPhotoRule(int count);

  /// No description provided for @addClassPickCamera.
  ///
  /// In id, this message translates to:
  /// **'Ambil foto'**
  String get addClassPickCamera;

  /// No description provided for @addClassPickGallery.
  ///
  /// In id, this message translates to:
  /// **'Dari galeri'**
  String get addClassPickGallery;

  /// No description provided for @addClassCropAdjustTitle.
  ///
  /// In id, this message translates to:
  /// **'Sesuaikan kotak daun pada contoh terakhir'**
  String get addClassCropAdjustTitle;

  /// No description provided for @addClassCountError.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan minimal 3 foto contoh supaya prototype stabil.'**
  String get addClassCountError;

  /// No description provided for @addClassSaveButton.
  ///
  /// In id, this message translates to:
  /// **'Simpan kelas'**
  String get addClassSaveButton;

  /// No description provided for @addClassSavedSnack.
  ///
  /// In id, this message translates to:
  /// **'Kelas baru tersimpan tanpa mengubah kelas lain.'**
  String get addClassSavedSnack;

  /// No description provided for @resultUnknownPromptTitle.
  ///
  /// In id, this message translates to:
  /// **'Gejala belum cocok dengan kelas bawaan'**
  String get resultUnknownPromptTitle;

  /// No description provided for @resultUnknownPromptBody.
  ///
  /// In id, this message translates to:
  /// **'Foto ini berada di luar ambang keyakinan. Simpan sebagai kelas daun tambahan?'**
  String get resultUnknownPromptBody;

  /// No description provided for @resultUnknownAddAction.
  ///
  /// In id, this message translates to:
  /// **'Tambah kelas baru'**
  String get resultUnknownAddAction;

  /// No description provided for @resultYoloCustomDisabledNote.
  ///
  /// In id, this message translates to:
  /// **'Kamu punya {count} kelas tambahan, tapi saat memakai YOLO26n hanya 10 kelas bawaan yang aktif.'**
  String resultYoloCustomDisabledNote(int count);

  /// No description provided for @adaptiveCommonCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get adaptiveCommonCancel;

  /// No description provided for @adaptiveCommonSave.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get adaptiveCommonSave;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
