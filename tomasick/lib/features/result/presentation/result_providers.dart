import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/app_config_provider.dart';
import '../../../core/detection/confidence_tier.dart';
import '../../../core/detection/detector_repository.dart';
import '../../../core/detection/result_summarizer.dart';
import '../../../core/detection/result_summarizer_provider.dart';
import '../../../core/detection/scan_summary.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/app_logger.dart';
import '../../history/data/drift_scan_repository.dart';
import '../../history/domain/scan_record.dart';
import '../../history/domain/scan_repository.dart';
import '../data/yolo_detector_repository.dart';
import '../domain/still_scan_input.dart';

/// Combined detection output, summary, and persistence metadata rendered on `SCR-04`.
class ResultAnalysisSuccess {
  /// Creates a [ResultAnalysisSuccess].
  const ResultAnalysisSuccess({
    required this.output,
    required this.summary,
    required this.config,
    this.savedScanId,
    this.saveFailure,
  });

  /// Normalized upright photo and detections in original coordinates.
  final StillDetectionOutput output;

  /// Summarized confidence tier and candidate classes (`FR-08..10`).
  final ScanSummary summary;

  /// Active threshold configuration used to render box colors.
  final AppConfig config;

  /// Persisted `scans.id` when `summary.tier != ConfidenceTier.notDetected` (`FR-16`).
  final int? savedScanId;

  /// Non-fatal persistence failure when saving to history failed (`ARCHITECTURE.md` §7).
  final Failure? saveFailure;
}

/// Runs single-image inference, summarization, and conditional history auto-save
/// for one [StillScanInput] (`SCR-04`, `FR-16`).
final resultAnalysisProvider = FutureProvider.autoDispose
    .family<Result<ResultAnalysisSuccess, Failure>, StillScanInput>((
      ref,
      StillScanInput input,
    ) async {
      final AppConfig config;
      try {
        config = await ref.watch(appConfigProvider.future);
      } catch (error) {
        return Err<ResultAnalysisSuccess, Failure>(
          ModelLoadFailure('Konfigurasi aplikasi gagal dimuat.', error),
        );
      }

      final DetectorRepository detector = ref.watch(detectorRepositoryProvider);
      final Result<StillDetectionOutput, Failure> detectionResult =
          await detector.detectImage(input.imageBytes);

      switch (detectionResult) {
        case Err<StillDetectionOutput, Failure>(:final failure):
          return Err<ResultAnalysisSuccess, Failure>(failure);
        case Success<StillDetectionOutput, Failure>(value: final output):
          final ResultSummarizer summarizer = ref.read(
            resultSummarizerProvider(config),
          );
          final ScanSummary summary = summarizer.summarize(output.detections);

          int? savedScanId;
          Failure? saveFailure;
          if (summary.tier != ConfidenceTier.notDetected) {
            final ScanRepository scanRepository = ref.read(
              scanRepositoryProvider,
            );
            final Result<ScanRecord, Failure> saveResult = await scanRepository
                .saveScan(
                  SaveScanRequest(
                    imageBytes: output.imageBytes,
                    source: input.source,
                    summary: summary,
                    detections: output.detections,
                    modelVersion: config.modelVersion,
                  ),
                );
            saveResult.when(
              success: (ScanRecord record) {
                savedScanId = record.id;
              },
              failure: (Failure failure) {
                saveFailure = failure;
                AppLogger.scope('history')
                    .warning('Auto-save scan to history failed: $failure');
              },
            );
          }

          return Success<ResultAnalysisSuccess, Failure>(
            ResultAnalysisSuccess(
              output: output,
              summary: summary,
              config: config,
              savedScanId: savedScanId,
              saveFailure: saveFailure,
            ),
          );
      }
    });
