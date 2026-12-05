import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../dashboard/domain/scan_severity.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../result/data/still_image_normalizer.dart';
import '../data/drift_scan_repository.dart';
import '../domain/history_calendar_helper.dart';
import '../domain/scan_record.dart';

/// Combined filter criteria for `SCR-06` History (`FR-17`, `FR-26`, `FR-29`).
class HistoryFilter {
  /// Creates a [HistoryFilter].
  const HistoryFilter({
    this.classId,
    this.needsAttentionOnly = false,
    this.locationId,
    this.unassignedLocationOnly = false,
    this.date,
  });

  /// Optional canonical `class_id` filter.
  final String? classId;

  /// When `true`, only shows confident high-severity unhandled scans.
  final bool needsAttentionOnly;

  /// Optional location tag ID filter.
  final int? locationId;

  /// When `true`, only shows scans with `locationId == null`.
  final bool unassignedLocationOnly;

  /// Optional local calendar day filter (`DateTime(year, month, day)`).
  final DateTime? date;

  /// Whether any filter criterion is active.
  bool get hasActiveFilter =>
      classId != null ||
      needsAttentionOnly ||
      locationId != null ||
      unassignedLocationOnly ||
      date != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is HistoryFilter &&
        other.classId == classId &&
        other.needsAttentionOnly == needsAttentionOnly &&
        other.locationId == locationId &&
        other.unassignedLocationOnly == unassignedLocationOnly &&
        other.date == date;
  }

  @override
  int get hashCode => Object.hash(
    classId,
    needsAttentionOnly,
    locationId,
    unassignedLocationOnly,
    date,
  );
}

/// Manages active filters on `SCR-06` History.
class HistoryFilterNotifier extends Notifier<HistoryFilter> {
  @override
  HistoryFilter build() => const HistoryFilter();

  /// Sets or clears the selected [classId] while preserving other active flags.
  void setClassFilter(String? classId) {
    final HistoryFilter next = HistoryFilter(
      classId: classId,
      needsAttentionOnly: state.needsAttentionOnly,
      locationId: state.locationId,
      unassignedLocationOnly: state.unassignedLocationOnly,
      date: state.date,
    );
    if (state != next) {
      state = next;
    }
  }

  /// Toggles the unhandled high-severity filter.
  void toggleNeedsAttention() {
    setNeedsAttentionOnly(!state.needsAttentionOnly);
  }

  /// Sets [value] for the unhandled high-severity filter.
  void setNeedsAttentionOnly(bool value, {bool resetOthers = false}) {
    final HistoryFilter next = resetOthers
        ? HistoryFilter(needsAttentionOnly: value)
        : HistoryFilter(
            classId: state.classId,
            needsAttentionOnly: value,
            locationId: state.locationId,
            unassignedLocationOnly: state.unassignedLocationOnly,
            date: state.date,
          );
    if (state != next) {
      state = next;
    }
  }

  /// Sets or clears the location filter on `SCR-06`.
  void setLocationFilter({int? locationId, bool unassignedOnly = false}) {
    final HistoryFilter next = HistoryFilter(
      classId: state.classId,
      needsAttentionOnly: state.needsAttentionOnly,
      locationId: unassignedOnly ? null : locationId,
      unassignedLocationOnly: unassignedOnly,
      date: state.date,
    );
    if (state != next) {
      state = next;
    }
  }

  /// Sets or clears the local calendar day filter on `SCR-06`.
  void setDateFilter(DateTime? date, {bool resetOthers = false}) {
    final DateTime? normalizedDate = date == null ? null : localDayOf(date);
    final HistoryFilter next = resetOthers
        ? HistoryFilter(date: normalizedDate)
        : HistoryFilter(
            classId: state.classId,
            needsAttentionOnly: state.needsAttentionOnly,
            locationId: state.locationId,
            unassignedLocationOnly: state.unassignedLocationOnly,
            date: normalizedDate,
          );
    if (state != next) {
      state = next;
    }
  }

  /// Resets all filters to show every saved scan.
  void clear() {
    if (state.hasActiveFilter) {
      state = const HistoryFilter();
    }
  }
}

/// Active filter provider for `SCR-06`.
final historyFilterProvider =
    NotifierProvider<HistoryFilterNotifier, HistoryFilter>(
      HistoryFilterNotifier.new,
    );

/// Persists the active photo index in `HistoryFannedPhotoCarousel` across
/// scroll recycling and tab/route transitions (`SCR-06`).
class HistoryGalleryIndexNotifier extends Notifier<int> {
  @override
  int build() => 0;

  /// Updates the active gallery photo index.
  void setIndex(int index) {
    final int next = index < 0 ? 0 : index;
    if (state != next) {
      state = next;
    }
  }
}

/// Persisted gallery photo index provider for `SCR-06`.
final historyGalleryIndexProvider =
    NotifierProvider<HistoryGalleryIndexNotifier, int>(
      HistoryGalleryIndexNotifier.new,
    );

/// Watches all persisted scans newest-first (`FR-17`).
final allHistoryScansProvider = StreamProvider.autoDispose<List<ScanRecord>>((
  Ref ref,
) {
  return ref.watch(scanRepositoryProvider).watchScans();
});

/// Applies [historyFilterProvider] over [allHistoryScansProvider].
final filteredHistoryScansProvider =
    Provider.autoDispose<AsyncValue<List<ScanRecord>>>((Ref ref) {
      final AsyncValue<List<ScanRecord>> allAsync = ref.watch(
        allHistoryScansProvider,
      );
      final HistoryFilter filter = ref.watch(historyFilterProvider);
      if (!filter.hasActiveFilter) {
        return allAsync;
      }

      final DiseaseSeverityLookup? lookup = filter.needsAttentionOnly
          ? ref.watch(diseaseSeverityLookupProvider)
          : null;
      final DateTime? filterDay = filter.date == null
          ? null
          : localDayOf(filter.date!);

      return allAsync.whenData(
        (List<ScanRecord> scans) => scans
            .where((ScanRecord scan) {
              if (filter.classId != null &&
                  scan.primaryClassId != filter.classId) {
                return false;
              }
              if (lookup != null &&
                  (severityOf(scan, lookup) != ScanSeverity.high ||
                      scan.isHandled)) {
                return false;
              }
              if (filter.unassignedLocationOnly && scan.locationId != null) {
                return false;
              }
              if (filter.locationId != null &&
                  scan.locationId != filter.locationId) {
                return false;
              }
              if (filterDay != null &&
                  localDayOf(scan.createdAt) != filterDay) {
                return false;
              }
              return true;
            })
            .toList(growable: false),
      );
    });

/// Aggregates hero & storage statistics across all persisted scans (`FR-18`).
final historyStatsProvider = Provider.autoDispose<HistoryStats>((Ref ref) {
  final AsyncValue<List<ScanRecord>> allAsync = ref.watch(
    allHistoryScansProvider,
  );
  return allAsync.when(
    data: (List<ScanRecord> scans) => HistoryStats.fromScans(scans),
    loading: HistoryStats.empty,
    error: (_, _) => const HistoryStats.empty(),
  );
});

/// Watches one scan detail record by ID for `SCR-06a`.
final historyDetailProvider = StreamProvider.autoDispose
    .family<ScanDetail?, int>((Ref ref, int scanId) {
      return ref.watch(scanRepositoryProvider).watchScanDetail(scanId);
    });

/// Reads saved JPEG bytes and header dimensions for `SCR-06a` in an isolate.
final historyDetailImageProvider = FutureProvider.autoDispose
    .family<NormalizedStillImage?, String>((
      Ref ref,
      String resolvedPath,
    ) async {
      return Isolate.run(() => _readStoredImageMetadata(resolvedPath));
    });

NormalizedStillImage? _readStoredImageMetadata(String resolvedPath) {
  final File file = File(resolvedPath);
  if (!file.existsSync()) return null;
  final Uint8List bytes = file.readAsBytesSync();
  if (bytes.isEmpty) return null;
  final img.Decoder? decoder = img.findDecoderForData(bytes);
  if (decoder == null) return null;
  final img.DecodeInfo? info;
  try {
    info = decoder.startDecode(bytes);
  } catch (_) {
    return null;
  }
  if (info == null || info.width <= 0 || info.height <= 0) {
    return null;
  }
  return NormalizedStillImage(
    bytes: bytes,
    width: info.width,
    height: info.height,
  );
}
