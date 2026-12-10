import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/widgets/floating_bottom_nav.dart';
import '../features/about/presentation/about_screen.dart';
import '../features/adaptive_models/presentation/model_switcher_screen.dart';
import '../features/adaptive_models/presentation/prototype_bank_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/disease_info/presentation/disease_detail_screen.dart';
import '../features/disease_info/presentation/encyclopedia_screen.dart';
import '../features/feedback/presentation/export_feedback_screen.dart';
import '../features/history/presentation/history_detail_screen.dart';
import '../features/history/presentation/history_screen.dart';
import '../features/onboarding/presentation/onboarding_controller.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';
import '../features/result/domain/still_scan_input.dart';
import '../features/result/presentation/result_screen.dart';
import '../features/scan/presentation/scan_screen.dart';
import 'nav_branch.dart';

/// Route paths defined in `TECH-DECISIONS.md` ADR-06.
abstract final class AppRoutes {
  /// Onboarding flow (`SCR-01`, wired in M3).
  static const String onboarding = '/onboarding';

  /// Default Dashboard home tab (`SCR-12`).
  static const String home = '/home';

  /// Builds a concrete home route highlighting [scanId].
  static String homeWithHighlight(int scanId) => '/home?highlight=$scanId';

  /// Live camera scan tab (`SCR-02`).
  static const String scan = '/scan';

  /// Still image result screen (`SCR-04`).
  static const String scanResult = '/scan/result';

  /// Local scan history tab (`SCR-06`).
  static const String history = '/history';

  /// Feedback ZIP export screen (`SCR-10`).
  static const String historyExport = '/history/export';

  /// Local scan history detail route pattern (`SCR-06a`).
  static const String historyDetailPattern = '/history/:id';

  /// Builds a concrete history detail route for [scanId].
  static String historyDetail(int scanId) => '/history/$scanId';

  /// Disease encyclopedia tab (`SCR-09`).
  static const String diseases = '/diseases';

  /// Disease detail route pattern (`SCR-05`).
  static const String diseaseDetailPattern = '/diseases/:classId';

  /// Builds a concrete disease detail route for [classId].
  static String diseaseDetail(String classId) =>
      '/diseases/${Uri.encodeComponent(classId)}';

  /// About screen tab (`SCR-11`).
  static const String about = '/about';

  /// Adaptive model switcher screen (`Phase 7.4`).
  static const String models = '/models';

  /// Versioned prototype bank screen (`Phase 7.4`).
  static const String prototypeBank = '/models/prototypes';
}

/// Tracks the currently active shell branch (`ADR-06`).
class ActiveNavBranchNotifier extends Notifier<NavBranch> {
  @override
  NavBranch build() => NavBranch.home;

  /// Updates the active navigation shell [branch].
  void setBranch(NavBranch branch) {
    if (state != branch) {
      state = branch;
    }
  }
}

/// Active navigation shell branch provider (`ARCHITECTURE.md` §6).
final activeNavBranchProvider =
    NotifierProvider<ActiveNavBranchNotifier, NavBranch>(
      ActiveNavBranchNotifier.new,
    );

/// Switches both [activeNavBranchProvider] and the enclosing shell to [branch].
void goToNavBranch(
  BuildContext context,
  WidgetRef ref,
  NavBranch branch, {
  bool initialLocation = false,
}) {
  ref.read(activeNavBranchProvider.notifier).setBranch(branch);
  StatefulNavigationShell.maybeOf(context)
      ?.goBranch(branch.index, initialLocation: initialLocation);
}

/// Whether onboarding has been completed (`FR-14`, backed by `onboardingControllerProvider`).
final onboardingDoneProvider = Provider<bool>(
  (ref) => ref.watch(onboardingControllerProvider),
);

/// Builder for the `/home` route so `SCR-12` can be overridden cleanly in tests.
final dashboardScreenBuilderProvider =
    Provider<Widget Function(BuildContext context, int? highlightScanId)>(
      (ref) =>
          (BuildContext _, int? highlightScanId) =>
              DashboardScreen(highlightScanId: highlightScanId),
    );

/// Builder for the `/scan` route so `SCR-02` can be overridden cleanly in tests.
final scanScreenBuilderProvider = Provider<WidgetBuilder>(
  (ref) =>
      (_) => const ScanScreen(),
);

/// Application `GoRouter` with 5-branch `StatefulShellRoute.indexedStack` (ADR-06).
final routerProvider = Provider<GoRouter>((ref) {
  final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(
    debugLabel: 'root',
  );
  final ValueNotifier<bool> onboardingListenable = ValueNotifier<bool>(
    ref.read(onboardingDoneProvider),
  );
  ref.listen<bool>(onboardingDoneProvider, (_, bool next) {
    onboardingListenable.value = next;
  });
  ref.onDispose(onboardingListenable.dispose);

  final GoRouter router = GoRouter(
    navigatorKey: rootNavigatorKey,
    initialLocation: AppRoutes.home,
    refreshListenable: onboardingListenable,
    redirect: (BuildContext context, GoRouterState state) {
      final bool done = onboardingListenable.value;
      final bool atOnboarding = state.matchedLocation == AppRoutes.onboarding;
      if (!done && !atOnboarding) {
        return AppRoutes.onboarding;
      }
      if (done && atOnboarding) {
        return AppRoutes.home;
      }
      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.onboarding,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          return const OnboardingScreen();
        },
      ),
      StatefulShellRoute.indexedStack(
        builder:
            (
              BuildContext context,
              GoRouterState state,
              StatefulNavigationShell navigationShell,
            ) {
              return _AppShellScaffold(navigationShell: navigationShell);
            },
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.home,
                builder: (BuildContext context, GoRouterState state) {
                  final int? highlightId = int.tryParse(
                    state.uri.queryParameters['highlight'] ?? '',
                  );
                  return Consumer(
                    builder:
                        (BuildContext context, WidgetRef ref, Widget? child) {
                          return ref.watch(dashboardScreenBuilderProvider)(
                            context,
                            highlightId,
                          );
                        },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.history,
                builder: (BuildContext context, GoRouterState state) {
                  return Consumer(
                    builder:
                        (BuildContext context, WidgetRef ref, Widget? child) {
                          return HistoryScreen(
                            onGoToScan: () =>
                                goToNavBranch(context, ref, NavBranch.scan),
                          );
                        },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.scan,
                builder: (BuildContext context, GoRouterState state) {
                  return Consumer(
                    builder:
                        (BuildContext context, WidgetRef ref, Widget? child) {
                          return ref.watch(scanScreenBuilderProvider)(context);
                        },
                  );
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.diseases,
                builder: (BuildContext context, GoRouterState state) {
                  return const EncyclopediaScreen();
                },
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: AppRoutes.about,
                builder: (BuildContext context, GoRouterState state) {
                  return const AboutScreen(showBack: false);
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.scanResult,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final StillScanInput? input = state.extra is StillScanInput
              ? state.extra! as StillScanInput
              : null;
          return ResultScreen(input: input);
        },
      ),
      GoRoute(
        path: AppRoutes.historyExport,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          return const ExportFeedbackScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.historyDetailPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final int? scanId = int.tryParse(state.pathParameters['id'] ?? '');
          return HistoryDetailScreen(scanId: scanId);
        },
      ),
      GoRoute(
        path: AppRoutes.diseaseDetailPattern,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          final String classId = state.pathParameters['classId'] ?? '';
          return DiseaseDetailScreen(classId: classId);
        },
      ),
      GoRoute(
        path: AppRoutes.models,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          return const ModelSwitcherScreen();
        },
      ),
      GoRoute(
        path: AppRoutes.prototypeBank,
        parentNavigatorKey: rootNavigatorKey,
        builder: (BuildContext context, GoRouterState state) {
          return const PrototypeBankScreen();
        },
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

class _AppShellScaffold extends ConsumerWidget {
  const _AppShellScaffold({required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onSelectBranch(WidgetRef ref, NavBranch branch) {
    ref.read(activeNavBranchProvider.notifier).setBranch(branch);
    navigationShell.goBranch(
      branch.index,
      initialLocation: branch.index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NavBranch currentBranch =
        NavBranch.values[navigationShell.currentIndex];
    if (ref.read(activeNavBranchProvider) != currentBranch) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ref.read(activeNavBranchProvider.notifier).setBranch(currentBranch);
        }
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          navigationShell,
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: FloatingBottomNav(
              currentBranch: currentBranch,
              onSelectBranch: (NavBranch branch) =>
                  _onSelectBranch(ref, branch),
            ),
          ),
        ],
      ),
    );
  }
}
