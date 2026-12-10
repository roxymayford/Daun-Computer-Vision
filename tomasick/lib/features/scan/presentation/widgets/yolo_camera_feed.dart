import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ultralytics_yolo/ultralytics_yolo.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/live_detection.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/fps_throttler.dart';
import '../scan_camera_handle.dart';

/// Builder signature for the live camera & detection feed (`SCR-02`).
typedef CameraFeedBuilder = Widget Function(
  BuildContext context, {
  required AppConfig config,
  required bool isActive,
  required bool torchEnabled,
  required ValueChanged<List<LiveDetection>> onDetections,
  required ValueChanged<String> onModelError,
  required VoidCallback onModelLoaded,
  ScanCameraHandle? captureHandle,
});

/// Overridable provider returning the live camera feed widget so widget tests
/// can inject a fake feed without invoking the native `ultralytics_yolo` view.
final cameraFeedBuilderProvider = Provider<CameraFeedBuilder>(
  (ref) =>
      (
        BuildContext context, {
        required AppConfig config,
        required bool isActive,
        required bool torchEnabled,
        required ValueChanged<List<LiveDetection>> onDetections,
        required ValueChanged<String> onModelError,
        required VoidCallback onModelLoaded,
        ScanCameraHandle? captureHandle,
      }) {
        return YoloCameraFeed(
          config: config,
          isActive: isActive,
          torchEnabled: torchEnabled,
          onDetections: onDetections,
          onModelError: onModelError,
          onModelLoaded: onModelLoaded,
          captureHandle: captureHandle,
        );
      },
);

/// Wraps [YOLOView] with native + Dart FPS capping (`FR-02`, `FR-03`).
class YoloCameraFeed extends StatefulWidget {
  /// Creates a [YoloCameraFeed].
  const YoloCameraFeed({
    super.key,
    required this.config,
    required this.isActive,
    required this.torchEnabled,
    required this.onDetections,
    required this.onModelError,
    required this.onModelLoaded,
    this.captureHandle,
  });

  /// Bundled configuration (`model_asset`, `plugin_conf_threshold`, `live_max_fps`).
  final AppConfig config;

  /// When `false`, unmounts [YOLOView] so native CameraX & LiteRT stop cleanly.
  final bool isActive;

  /// Desired flashlight state.
  final bool torchEnabled;

  /// Receives throttled detections for each processed frame.
  final ValueChanged<List<LiveDetection>> onDetections;

  /// Called when model loading fails.
  final ValueChanged<String> onModelError;

  /// Called when model finishes loading.
  final VoidCallback onModelLoaded;

  /// Optional handle enabling `SCR-02` to trigger still photo capture (`FR-05`).
  final ScanCameraHandle? captureHandle;

  @override
  State<YoloCameraFeed> createState() => _YoloCameraFeedState();
}

class _YoloCameraFeedState extends State<YoloCameraFeed> {
  static final Logger _log = AppLogger.scope('scan.yolo');

  late final YOLOViewController _controller;
  late FpsThrottler _throttler;
  DateTime? _loadStartedAt;
  DateTime? _lastFpsLogAt;
  double _fpsSum = 0;
  int _fpsSamples = 0;

  @override
  void initState() {
    super.initState();
    _controller = YOLOViewController();
    _controller.setShowOverlays(false);
    _throttler = FpsThrottler(maxFps: widget.config.liveMaxFps);
    if (widget.isActive) {
      _loadStartedAt = DateTime.now();
    }
    _syncCaptureHandle();
  }

  @override
  void didUpdateWidget(covariant YoloCameraFeed oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.captureHandle, widget.captureHandle)) {
      oldWidget.captureHandle?.detach(_captureRawStill);
    }
    if (oldWidget.config.liveMaxFps != widget.config.liveMaxFps) {
      _throttler = FpsThrottler(maxFps: widget.config.liveMaxFps);
    }
    if (!oldWidget.isActive && widget.isActive) {
      _throttler.reset();
      _loadStartedAt = DateTime.now();
    }
    if (widget.isActive && oldWidget.torchEnabled != widget.torchEnabled) {
      _controller.setTorchMode(widget.torchEnabled);
    }
    _syncCaptureHandle();
  }

  @override
  void dispose() {
    widget.captureHandle?.detach(_captureRawStill);
    _controller.dispose();
    super.dispose();
  }

  void _syncCaptureHandle() {
    if (widget.isActive) {
      widget.captureHandle?.attach(_captureRawStill);
    } else {
      widget.captureHandle?.detach(_captureRawStill);
    }
  }

  Future<Uint8List?> _captureRawStill() async {
    if (!widget.isActive) return null;
    try {
      return await _controller.capturePhoto(withOverlays: false);
    } catch (error) {
      _log.warning('capturePhoto failed', error);
      return null;
    }
  }

  void _handleResult(List<YOLOResult> results) {
    if (!widget.isActive || !_throttler.shouldProcess()) {
      return;
    }
    final List<LiveDetection> mapped = <LiveDetection>[];
    for (final YOLOResult item in results) {
      final String classId =
          classIdFromIndex(item.classIndex) ?? item.className;
      final Rect norm = item.normalizedBox;
      mapped.add(
        LiveDetection(
          classId: classId,
          score: item.confidence,
          box: NormalizedBox(
            left: norm.left,
            top: norm.top,
            right: norm.right,
            bottom: norm.bottom,
          ),
        ),
      );
    }
    widget.onDetections(mapped);
  }

  void _handlePerformanceMetrics(YOLOPerformanceMetrics metrics) {
    _fpsSum += metrics.fps;
    _fpsSamples++;
    final DateTime now = DateTime.now();
    final DateTime? lastLog = _lastFpsLogAt;
    if (lastLog == null || now.difference(lastLog).inSeconds >= 10) {
      final double avgFps = _fpsSum / _fpsSamples;
      _log.fine(
        'Live inference avg=${avgFps.toStringAsFixed(1)} FPS, '
        'lastProc=${metrics.processingTimeMs.toStringAsFixed(1)} ms',
      );
      _lastFpsLogAt = now;
      _fpsSum = 0;
      _fpsSamples = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isActive) {
      return const ColoredBox(color: AppColors.cameraBackdrop);
    }

    return YOLOView(
      modelPath: widget.config.modelAsset,
      task: YOLOTask.detect,
      controller: _controller,
      confidenceThreshold: widget.config.pluginConfThreshold,
      useGpu: false,
      streamingConfig: YOLOStreamingConfig.throttled(
        maxFPS: widget.config.liveMaxFps,
        inferenceFrequency: widget.config.liveMaxFps,
        includeProcessingTimeMs: true,
        includeFps: true,
      ),
      onResult: _handleResult,
      onPerformanceMetrics: _handlePerformanceMetrics,
      onModelLoad: (String modelPath, YOLOTask? task) {
        final DateTime? startedAt = _loadStartedAt;
        if (startedAt != null) {
          final int elapsedMs = DateTime.now()
              .difference(startedAt)
              .inMilliseconds;
          _log.info('Loaded model $modelPath in ${elapsedMs}ms');
        }
        if (widget.torchEnabled) {
          _controller.setTorchMode(true);
        }
        widget.onModelLoaded();
      },
      onModelError: (Object error, String modelPath, YOLOTask? task) {
        _log.severe('Failed to load model $modelPath', error);
        widget.onModelError(error.toString());
      },
    );
  }
}
