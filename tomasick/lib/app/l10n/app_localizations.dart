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

  /// No description provided for @scanFeatureNextMilestone.
  ///
  /// In id, this message translates to:
  /// **'Analisis foto diam akan aktif setelah tahap berikutnya selesai.'**
  String get scanFeatureNextMilestone;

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

  /// No description provided for @encyclopediaPlaceholderTitle.
  ///
  /// In id, this message translates to:
  /// **'Ensiklopedia penyakit'**
  String get encyclopediaPlaceholderTitle;

  /// No description provided for @encyclopediaPlaceholderBody.
  ///
  /// In id, this message translates to:
  /// **'Panduan gejala dan penanganan 10 kondisi daun tomat akan tampil di sini.'**
  String get encyclopediaPlaceholderBody;

  /// No description provided for @encyclopediaClassesHeader.
  ///
  /// In id, this message translates to:
  /// **'Kelas yang dikenali model'**
  String get encyclopediaClassesHeader;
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
