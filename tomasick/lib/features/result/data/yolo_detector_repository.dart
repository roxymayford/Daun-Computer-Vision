import 'dart:async';
import 'dart:isolate';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/app_config_provider.dart';
import '../../../core/detection/detection.dart';
import '../../../core/detection/detector_repository.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/app_logger.dart';
import 'still_image_normalizer.dart';
import 'yolo_predict_parser.dart';

/// Abstraction over single-image `YOLO` prediction for dependency injection
/// and unit testing (`TESTING.md` §1).
abstract class YoloSingleImageClient {
  /// Ensures the underlying LiteRT model from [config] is loaded.
  Future<void> ensureLoaded(AppConfig config);

  /// Runs single-image inference on [imageBytes].
  Future<Map<String, dynamic>> predict(
    Uint8List imageBytes, {
    required double confidenceThreshold,
  });

  /// Releases native resources held by the client.
  Future<void> dispose();
}

/// Default `ultralytics_yolo` single-image client (`ADR-04`).
class UltralyticsYoloSingleImageClient implements YoloSingleImageClient {
  YOLO? _yolo;
  String? _loadedModelAsset;
  Future<void>? _loadingFuture;

  @override
  Future<void> ensureLoaded(AppConfig config) async {
    if (_yolo != null &&
        _yolo!.isInitialized &&
        _loadedModelAsset == config.modelAsset) {
      return;
    }

    if (_loadingFuture != null) {
      await _loadingFuture;
      if (_yolo != null &&
          _yolo!.isInitialized &&
          _loadedModelAsset == config.modelAsset) {
        return;
      }
    }

    final Future<void> loadTask = _loadInternal(config);
    _loadingFuture = loadTask;
    try {
      await loadTask;
    } finally {
      if (identical(_loadingFuture, loadTask)) {
        _loadingFuture = null;
      }
    }
  }

  Future<void> _loadInternal(AppConfig config) async {
    final YOLO? previous = _yolo;
    if (previous != null && _loadedModelAsset != config.modelAsset) {
      _yolo = null;
      _loadedModelAsset = null;
      await previous.dispose();
    }

    final YOLO instance =
        _yolo ??
        YOLO(
          modelPath: config.modelAsset,
          task: YOLOTask.detect,
          useGpu: false,
        );
    final bool ok = await instance.loadModel();
    if (!ok) {
      throw ModelLoadingException('YOLO.loadModel returned false.');
    }
    _yolo = instance;
    _loadedModelAsset = config.modelAsset;
  }

  @override
  Future<Map<String, dynamic>> predict(
    Uint8List imageBytes, {
    required double confidenceThreshold,
  }) async {
    final YOLO? instance = _yolo;
    if (instance == null || !instance.isInitialized) {
      throw ModelNotLoadedException('Model has not been loaded.');
    }
    return instance.predict(
      imageBytes,
      confidenceThreshold: confidenceThreshold,
    );
  }

  @override
  Future<void> dispose() async {
    final YOLO? instance = _yolo;
    _yolo = null;
    _loadedModelAsset = null;
    if (instance != null) {
      await instance.dispose();
    }
  }
}

/// [DetectorRepository] backed by `YOLO.predict` (`ADR-04`, `FR-05`, `FR-06`).
class YoloDetectorRepository implements DetectorRepository {
  /// Creates a [YoloDetectorRepository].
  YoloDetectorRepository({required this.loadConfig, required this.client});

  static final Logger _log = AppLogger.scope('result.detector');

  /// Asynchronous loader providing runtime thresholds and model config.
  final Future<AppConfig> Function() loadConfig;

  /// Underlying single-image YOLO client.
  final YoloSingleImageClient client;

  @override
  Future<Result<StillDetectionOutput, Failure>> detectImage(
    Uint8List imageBytes,
  ) async {
    if (imageBytes.isEmpty) {
      return const Err<StillDetectionOutput, Failure>(
        ImageDecodeFailure('Berkas gambar kosong atau tidak terbaca.'),
      );
    }

    final AppConfig config;
    try {
      config = await loadConfig();
    } catch (error) {
      _log.severe('Failed to load app config before detection', error);
      return Err<StillDetectionOutput, Failure>(
        ModelLoadFailure('Konfigurasi deteksi gagal dimuat.', error),
      );
    }

    final NormalizedStillImage? normalized;
    try {
      normalized = await Isolate.run(
        () => StillImageNormalizer.normalize(imageBytes),
      );
    } catch (error) {
      _log.warning('Still image normalization failed', error);
      return Err<StillDetectionOutput, Failure>(
        ImageDecodeFailure('Gambar tidak dapat dibaca.', error),
      );
    }

    if (normalized == null) {
      return const Err<StillDetectionOutput, Failure>(
        ImageDecodeFailure('Format gambar tidak didukung atau berkas rusak.'),
      );
    }

    try {
      await client.ensureLoaded(config);
    } catch (error) {
      _log.severe('Failed to load single-image YOLO model', error);
      return Err<StillDetectionOutput, Failure>(
        ModelLoadFailure('Model deteksi gagal dimuat.', error),
      );
    }

    final Stopwatch stopwatch = Stopwatch()..start();
    final Map<String, dynamic> rawResponse;
    try {
      rawResponse = await client.predict(
        normalized.bytes,
        confidenceThreshold: config.pluginConfThreshold,
      );
    } on InvalidInputException catch (error) {
      _log.warning('Invalid image passed to YOLO.predict', error);
      return Err<StillDetectionOutput, Failure>(
        ImageDecodeFailure('Gambar gagal didekode oleh mesin deteksi.', error),
      );
    } on PlatformException catch (error) {
      if (error.code == 'image_error' || error.code == 'INVALID_IMAGE') {
        _log.warning('Platform failed to decode still image', error);
        return Err<StillDetectionOutput, Failure>(
          ImageDecodeFailure('Gambar gagal diproses.', error),
        );
      }
      _log.severe('Platform error during still-image inference', error);
      return Err<StillDetectionOutput, Failure>(
        ModelLoadFailure('Analisis gambar gagal dijalankan.', error),
      );
    } on InferenceException catch (error) {
      if (error.message.contains('decode image')) {
        _log.warning('Inference failed decoding still image', error);
        return Err<StillDetectionOutput, Failure>(
          ImageDecodeFailure('Gambar gagal dibaca oleh model.', error),
        );
      }
      _log.severe('Inference failure during still-image prediction', error);
      return Err<StillDetectionOutput, Failure>(
        ModelLoadFailure('Analisis gambar gagal dijalankan.', error),
      );
    } catch (error) {
      _log.severe('Unexpected failure during still-image prediction', error);
      return Err<StillDetectionOutput, Failure>(
        ModelLoadFailure('Terjadi kesalahan saat menganalisis foto.', error),
      );
    } finally {
      stopwatch.stop();
    }

    final double elapsedMs =
        (rawResponse['speed'] as num?)?.toDouble() ??
        stopwatch.elapsedMicroseconds / 1000.0;
    final List<Detection> detections = parseYoloPredictResponse(
      rawResponse,
      fallbackWidth: normalized.width,
      fallbackHeight: normalized.height,
      minConfidence: config.tierUncertainMin,
    );

    _log.info(
      'Still prediction finished in ${stopwatch.elapsedMilliseconds}ms '
      '(${detections.length} detections, ${normalized.width}x${normalized.height})',
    );

    return Success<StillDetectionOutput, Failure>(
      StillDetectionOutput(
        imageBytes: normalized.bytes,
        imageWidth: normalized.width,
        imageHeight: normalized.height,
        detections: detections,
        inferenceMs: elapsedMs,
      ),
    );
  }
}

/// Provides the single-image [YoloSingleImageClient] instance.
final yoloSingleImageClientProvider = Provider<YoloSingleImageClient>((ref) {
  final UltralyticsYoloSingleImageClient client =
      UltralyticsYoloSingleImageClient();
  ref.onDispose(client.dispose);
  return client;
});

/// Provides [DetectorRepository] for `SCR-04` (`ARCHITECTURE.md` §3).
final detectorRepositoryProvider = Provider<DetectorRepository>((ref) {
  final YoloSingleImageClient client = ref.watch(yoloSingleImageClientProvider);
  return YoloDetectorRepository(
    loadConfig: () => ref.read(appConfigProvider.future),
    client: client,
  );
});
