import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../disease_info/domain/disease_info.dart';
import '../../disease_info/presentation/disease_providers.dart';
import '../../history/domain/scan_record.dart';
import '../../history/presentation/history_providers.dart';
import '../data/asset_tips_repository.dart';
import '../domain/daily_tip.dart';
import '../domain/dashboard_summary.dart';
import '../domain/scan_severity.dart';

/// Injectable clock for deterministic Dashboard summary & daily tip tests.
final dashboardNowProvider = Provider<DateTime Function()>(
  (Ref ref) => DateTime.now,
);

/// Map from `classId` to [DiseaseInfo] loaded from `assets/data/diseases.json`.
final diseaseInfoMapProvider = Provider<Map<String, DiseaseInfo>>((Ref ref) {
  final AsyncValue<Result<List<DiseaseInfo>, Failure>> listAsync = ref.watch(
    diseaseListProvider,
  );
  return listAsync.whenOrNull(
        data: (Result<List<DiseaseInfo>, Failure> res) => res.when(
          success: (List<DiseaseInfo> list) => <String, DiseaseInfo>{
            for (final DiseaseInfo info in list) info.classId: info,
          },
          failure: (_) => const <String, DiseaseInfo>{},
        ),
      ) ??
      const <String, DiseaseInfo>{};
});

DiseaseSeverity _defaultFallbackSeverity(String classId) {
  return switch (classId) {
    'healthy' => DiseaseSeverity.none,
    'late_blight' ||
    'mosaic_virus' ||
    'yellow_leaf_curl' => DiseaseSeverity.high,
    _ => DiseaseSeverity.medium,
  };
}

/// Resolves [DiseaseSeverity] for a canonical `classId` from `diseases.json`
/// (`ADR-15`).
final diseaseSeverityLookupProvider = Provider<DiseaseSeverityLookup>((
  Ref ref,
) {
  final Map<String, DiseaseInfo> byId = ref.watch(diseaseInfoMapProvider);
  if (byId.isEmpty) {
    return _defaultFallbackSeverity;
  }
  return (String classId) =>
      byId[classId]?.severity ?? _defaultFallbackSeverity(classId);
});

/// Active location filter scope on `SCR-12` Beranda (`FR-29`).
enum DashboardLocationScope {
  /// Show scans from all locations including unassigned.
  all,

  /// Show scans assigned to a specific [DashboardLocationFilter.locationId].
  assigned,

  /// Show scans with `locationId == null`.
  unassigned,
}

/// Location filter selection on `SCR-12` Beranda (`FR-29`).
class DashboardLocationFilter {
  /// Shows all scans across every location.
  const DashboardLocationFilter.all()
    : scope = DashboardLocationScope.all,
      locationId = null;

  /// Shows only scans tagged with [id].
  const DashboardLocationFilter.assigned(int id)
    : scope = DashboardLocationScope.assigned,
      locationId = id;

  /// Shows only scans without a location tag.
  const DashboardLocationFilter.unassigned()
    : scope = DashboardLocationScope.unassigned,
      locationId = null;

  /// Active scope.
  final DashboardLocationScope scope;

  /// Target location ID when [scope] is [DashboardLocationScope.assigned].
  final int? locationId;

  /// Returns whether [scan] matches this filter.
  bool matches(ScanRecord scan) {
    return switch (scope) {
      DashboardLocationScope.all => true,
      DashboardLocationScope.assigned => scan.locationId == locationId,
      DashboardLocationScope.unassigned => scan.locationId == null,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DashboardLocationFilter &&
        other.scope == scope &&
        other.locationId == locationId;
  }

  @override
  int get hashCode => Object.hash(scope, locationId);
}

/// Manages the selected location filter chip on `SCR-12`.
class DashboardLocationFilterNotifier
    extends Notifier<DashboardLocationFilter> {
  @override
  DashboardLocationFilter build() => const DashboardLocationFilter.all();

  /// Updates the active location filter.
  void setFilter(DashboardLocationFilter filter) {
    if (state != filter) {
      state = filter;
    }
  }

  /// Resets the filter back to all locations.
  void reset() => setFilter(const DashboardLocationFilter.all());
}

/// Active location filter provider for `SCR-12` (`FR-29`).
final dashboardLocationFilterProvider =
    NotifierProvider<DashboardLocationFilterNotifier, DashboardLocationFilter>(
      DashboardLocationFilterNotifier.new,
    );

/// Applies [dashboardLocationFilterProvider] over [allHistoryScansProvider].
final filteredDashboardScansProvider =
    Provider.autoDispose<AsyncValue<List<ScanRecord>>>((Ref ref) {
      final AsyncValue<List<ScanRecord>> allAsync = ref.watch(
        allHistoryScansProvider,
      );
      final DashboardLocationFilter filter = ref.watch(
        dashboardLocationFilterProvider,
      );
      if (filter.scope == DashboardLocationScope.all) {
        return allAsync;
      }
      return allAsync.whenData(
        (List<ScanRecord> scans) =>
            scans.where(filter.matches).toList(growable: false),
      );
    });

/// Aggregated summary for `SCR-12` sections 1 through 5 (`FR-25..27`).
final dashboardSummaryProvider =
    Provider.autoDispose<AsyncValue<DashboardSummary>>((Ref ref) {
      final AsyncValue<List<ScanRecord>> scansAsync = ref.watch(
        filteredDashboardScansProvider,
      );
      final DiseaseSeverityLookup lookup = ref.watch(
        diseaseSeverityLookupProvider,
      );
      final DateTime now = ref.watch(dashboardNowProvider)();
      return scansAsync.whenData(
        (List<ScanRecord> scans) =>
            DashboardSummary.fromScans(scans, lookup, now: now),
      );
    });

/// Resolves today's daily tip from `assets/data/tips.json` (`FR-28`).
final dailyTipProvider = FutureProvider.autoDispose<DailyTip?>((Ref ref) async {
  final Result<List<DailyTip>, Failure> res = await ref
      .watch(tipsRepositoryProvider)
      .getAll();
  final DateTime now = ref.watch(dashboardNowProvider)();
  return res.when(
    success: (List<DailyTip> tips) => pickDailyTip(tips, now),
    failure: (_) => null,
  );
});
