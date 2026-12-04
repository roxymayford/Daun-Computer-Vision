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

  /// No description provided for @scanTipsPreviewMessage.
  ///
  /// In id, this message translates to:
  /// **'Pastikan satu daun tomat masuk penuh ke bingkai dengan cahaya cukup dan tangan stabil.'**
  String get scanTipsPreviewMessage;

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

  /// No description provided for @resultFeedbackSoon.
  ///
  /// In id, this message translates to:
  /// **'Fitur koreksi hasil akan hadir pada pembaruan berikutnya.'**
  String get resultFeedbackSoon;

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

  /// No description provided for @encyclopediaAboutSoon.
  ///
  /// In id, this message translates to:
  /// **'Halaman Tentang akan tersedia pada pembaruan berikutnya.'**
  String get encyclopediaAboutSoon;

  /// No description provided for @encyclopediaLoadError.
  ///
  /// In id, this message translates to:
  /// **'Daftar penyakit gagal dimuat dari aset aplikasi.'**
  String get encyclopediaLoadError;

  /// No description provided for @historyPlaceholderTitle.
  ///
  /// In id, this message translates to:
  /// **'Riwayat scan'**
  String get historyPlaceholderTitle;

  /// No description provided for @historyPlaceholderBody.
  ///
  /// In id, this message translates to:
  /// **'Foto hasil pemeriksaan yang tersimpan di ponsel akan tampil di halaman ini.'**
  String get historyPlaceholderBody;

  /// No description provided for @historyGoToScanButton.
  ///
  /// In id, this message translates to:
  /// **'Mulai scan daun'**
  String get historyGoToScanButton;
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
