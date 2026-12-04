import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';

/// Combined localization delegates compatible with `package:material_ui`.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ];

/// Supported locales for tomasick.
const List<Locale> appSupportedLocales = AppLocalizations.supportedLocales;
