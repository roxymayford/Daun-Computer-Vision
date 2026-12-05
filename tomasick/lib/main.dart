import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/l10n/app_l10n.dart';
import 'app/l10n/app_localizations.dart';
import 'app/router.dart';
import 'core/db/app_database.dart';
import 'core/db/database_provider.dart';
import 'core/errors/failure.dart';
import 'core/errors/result.dart';
import 'core/logging/app_logger.dart';
import 'core/storage/image_store.dart';
import 'core/theme/app_theme.dart';
import 'features/feedback/data/drift_feedback_repository.dart';
import 'features/feedback/domain/feedback_repository.dart';
import 'features/history/data/drift_scan_repository.dart';
import 'features/history/domain/scan_repository.dart';
import 'features/onboarding/data/shared_preferences_onboarding_repository.dart';
import 'features/onboarding/presentation/onboarding_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppLogger.init();
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  final AppDatabase database = AppDatabase();
  final ImageStore imageStore = ImageStore();
  final ScanRepository scanRepository = DriftScanRepository(
    db: database,
    imageStore: imageStore,
  );
  final FeedbackRepository feedbackRepository = DriftFeedbackRepository(
    db: database,
    imageStore: imageStore,
  );
  unawaited(
    scanRepository.cleanupOrphanFiles().then((Result<int, Failure> res) {
      res.when(
        success: (int deleted) {
          if (deleted > 0) {
            AppLogger.root.info('Cleaned up $deleted orphan media file(s).');
          }
        },
        failure: (Failure failure) {
          AppLogger.root.warning('Orphan file cleanup failed: $failure');
        },
      );
    }),
  );

  runApp(
    ProviderScope(
      overrides: [
        onboardingRepositoryProvider.overrideWithValue(
          SharedPreferencesOnboardingRepository(prefs),
        ),
        appDatabaseProvider.overrideWithValue(database),
        imageStoreProvider.overrideWithValue(imageStore),
        scanRepositoryProvider.overrideWithValue(scanRepository),
        feedbackRepositoryProvider.overrideWithValue(feedbackRepository),
      ],
      child: const TomasickApp(),
    ),
  );
}

/// Root widget for the offline tomato leaf disease detection app.
class TomasickApp extends ConsumerWidget {
  /// Creates [TomasickApp].
  const TomasickApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final GoRouter router = ref.watch(routerProvider);

    return MaterialApp.router(
      onGenerateTitle: (BuildContext context) =>
          AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: appSupportedLocales,
      locale: const Locale('id'),
    );
  }
}
