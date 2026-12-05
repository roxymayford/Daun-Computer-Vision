import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/l10n/app_l10n.dart';
import 'app/l10n/app_localizations.dart';
import 'app/nav_branch.dart';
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
import 'features/intro/presentation/intro_reveal_overlay.dart';
import 'features/locations/data/drift_location_repository.dart';
import 'features/locations/domain/location_repository.dart';
import 'features/onboarding/data/shared_preferences_onboarding_repository.dart';
import 'features/onboarding/presentation/onboarding_controller.dart';
import 'features/reminders/data/drift_reminder_repository.dart';
import 'features/reminders/data/local_notification_reminder_scheduler.dart';
import 'features/reminders/domain/reminder_repository.dart';
import 'features/reminders/domain/reminder_scheduler.dart';
import 'features/reminders/presentation/reminder_providers.dart';
import 'features/weather/presentation/weather_providers.dart';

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
  final LocationRepository locationRepository = DriftLocationRepository(
    db: database,
  );
  final StreamController<int> reminderTapStream =
      StreamController<int>.broadcast();
  final ReminderScheduler reminderScheduler =
      LocalNotificationReminderScheduler();
  try {
    await reminderScheduler.initialize(onTapScanId: reminderTapStream.add);
  } catch (error, stackTrace) {
    AppLogger.root.warning(
      'Failed to initialize reminder notifications',
      error,
      stackTrace,
    );
  }
  final ReminderRepository reminderRepository = DriftReminderRepository(
    db: database,
    scheduler: reminderScheduler,
  );
  unawaited(reminderRepository.reconcileExpired());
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
        sharedPreferencesProvider.overrideWithValue(prefs),
        onboardingRepositoryProvider.overrideWithValue(
          SharedPreferencesOnboardingRepository(prefs),
        ),
        appDatabaseProvider.overrideWithValue(database),
        imageStoreProvider.overrideWithValue(imageStore),
        scanRepositoryProvider.overrideWithValue(scanRepository),
        feedbackRepositoryProvider.overrideWithValue(feedbackRepository),
        locationRepositoryProvider.overrideWithValue(locationRepository),
        reminderSchedulerProvider.overrideWithValue(reminderScheduler),
        reminderRepositoryProvider.overrideWithValue(reminderRepository),
        reminderTapStreamProvider.overrideWithValue(reminderTapStream.stream),
      ],
      child: const TomasickApp(),
    ),
  );
}

/// Root widget for the offline tomato leaf disease detection app.
class TomasickApp extends ConsumerStatefulWidget {
  /// Creates [TomasickApp].
  const TomasickApp({super.key, this.showIntro = true});

  /// Whether to show the expanding hero reveal intro on startup.
  final bool showIntro;

  @override
  ConsumerState<TomasickApp> createState() => _TomasickAppState();
}

class _TomasickAppState extends ConsumerState<TomasickApp> {
  StreamSubscription<int>? _reminderTapSub;
  late bool _showIntro = widget.showIntro;

  @override
  void initState() {
    super.initState();
    _reminderTapSub = ref
        .read(reminderTapStreamProvider)
        ?.listen(_openHighlightedScan);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _consumeColdStartReminder(),
    );
  }

  Future<void> _consumeColdStartReminder() async {
    final int? scanId = await ref
        .read(reminderSchedulerProvider)
        .consumeLaunchScanId();
    if (scanId != null && mounted) {
      _openHighlightedScan(scanId);
    }
  }

  void _openHighlightedScan(int scanId) {
    if (!mounted || !ref.read(onboardingDoneProvider)) return;
    ref.read(activeNavBranchProvider.notifier).setBranch(NavBranch.home);
    ref.read(routerProvider).go(AppRoutes.homeWithHighlight(scanId));
  }

  @override
  void dispose() {
    unawaited(_reminderTapSub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      builder: (BuildContext context, Widget? child) {
        final Widget content = child ?? const SizedBox.shrink();
        if (!_showIntro) return content;
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            content,
            IntroRevealOverlay(
              onFinished: () {
                if (mounted) {
                  setState(() => _showIntro = false);
                }
              },
            ),
          ],
        );
      },
    );
  }
}
