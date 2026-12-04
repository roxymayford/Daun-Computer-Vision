import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/app_config_provider.dart';
import '../../../core/detection/detector_repository.dart';
import '../../../core/detection/result_summarizer.dart';
import '../../../core/detection/result_summarizer_provider.dart';
import '../../../core/detection/scan_summary.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../data/yolo_detector_repository.dart';
import '../domain/still_scan_input.dart';

/// Combined detection output and summary rendered on `SCR-04`.
class ResultAnalysisSuccess {
  /// Creates a [ResultAnalysisSuccess].
  const ResultAnalysisSuccess({
    required this.output,
    required this.summary,
    required this.config,
  });

  /// Normalized upright photo and detections in original coordinates.
  final StillDetectionOutput output;

  /// Summarized confidence tier and candidate classes (`FR-08..10`).
  final ScanSummary summary;

  /// Active threshold configuration used to render box colors.
  final AppConfig config;
}

/// Runs single-image inference + summarization for one [StillScanInput] (`SCR-04`).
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

      return detectionResult.when(
        success: (StillDetectionOutput output) {
          final ResultSummarizer summarizer = ref.read(
            resultSummarizerProvider(config),
          );
          final ScanSummary summary = summarizer.summarize(output.detections);
          return Success<ResultAnalysisSuccess, Failure>(
            ResultAnalysisSuccess(
              output: output,
              summary: summary,
              config: config,
            ),
          );
        },
        failure: (Failure failure) =>
            Err<ResultAnalysisSuccess, Failure>(failure),
      );
    });
