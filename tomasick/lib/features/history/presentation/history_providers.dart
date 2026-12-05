import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image/image.dart' as img;

import '../../result/data/still_image_normalizer.dart';
import '../data/drift_scan_repository.dart';
import '../domain/scan_record.dart';

/// Selected class ID filter on `SCR-06` (`null` means show all scans).
class HistoryClassFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  /// Selects a [classId] filter (`null` clears filtering).
  void setFilter(String? classId) {
    if (state != classId) {
      state = classId;
    }
  }
}

/// Active class filter provider for `SCR-06`.
final historyClassFilterProvider =
    NotifierProvider<HistoryClassFilterNotifier, String?>(
      HistoryClassFilterNotifier.new,
    );

/// Watches all persisted scans newest-first (`FR-17`).
final allHistoryScansProvider = StreamProvider.autoDispose<List<ScanRecord>>((
  Ref ref,
) {
  return ref.watch(scanRepositoryProvider).watchScans();
});

/// Applies [historyClassFilterProvider] over [allHistoryScansProvider].
final filteredHistoryScansProvider =
    Provider.autoDispose<AsyncValue<List<ScanRecord>>>((Ref ref) {
      final AsyncValue<List<ScanRecord>> allAsync = ref.watch(
        allHistoryScansProvider,
      );
      final String? activeFilter = ref.watch(historyClassFilterProvider);
      if (activeFilter == null) {
        return allAsync;
      }
      return allAsync.whenData(
        (List<ScanRecord> scans) => scans
            .where((ScanRecord scan) => scan.primaryClassId == activeFilter)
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
