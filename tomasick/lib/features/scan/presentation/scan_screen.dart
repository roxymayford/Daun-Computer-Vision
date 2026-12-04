import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_config_provider.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/confidence_tier.dart';
import '../../../../core/detection/live_detection.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/detection/scan_summary.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../result/domain/still_scan_input.dart';
import '../data/image_picker_gallery_repository.dart';
import '../domain/camera_permission_state.dart';
import '../domain/live_stabilizer.dart';
import 'camera_permission_controller.dart';
import 'scan_camera_handle.dart';
import 'scan_lifecycle_controller.dart';
import 'widgets/camera_permission_denied_view.dart';
import 'widgets/detection_box_overlay.dart';
import 'widgets/photo_tips_sheet.dart';
import 'widgets/yolo_camera_feed.dart';

/// `SCR-02`: Default live camera detection screen (`FR-02`, `FR-03`, `FR-22`).
class ScanScreen extends ConsumerStatefulWidget {
  /// Creates [ScanScreen].
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  late final AppLifecycleListener _lifecycleListener;
  final ScanCameraHandle _captureHandle = ScanCameraHandle();
  List<LiveDetection> _detections = const <LiveDetection>[];
  ScanSummary _liveSummary = LiveStabilizer.emptySummary;
  LiveStabilizer? _stabilizer;
  bool _torchEnabled = false;
  bool _modelReady = false;
  bool _isBusy = false;
  String? _modelError;
  int _feedAttempt = 0;
  bool _hasAutoRequestedPermission = false;

  LiveStabilizer _stabilizerFor(AppConfig config) {
    final LiveStabilizer? existing = _stabilizer;
    if (existing != null && existing.config == config) {
      return existing;
    }
    final LiveStabilizer created = LiveStabilizer(config: config);
    _stabilizer = created;
    return created;
  }

  void _resetLiveState() {
    _stabilizer?.reset();
    _detections = const <LiveDetection>[];
    _liveSummary = LiveStabilizer.emptySummary;
  }

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onResume: _onAppResumed,
      onInactive: _onAppBackgrounded,
      onPause: _onAppBackgrounded,
      onHide: _onAppBackgrounded,
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  void _onAppResumed() {
    if (!mounted) return;
    ref.read(scanLifecycleControllerProvider.notifier).setAppResumed(true);
    ref.read(cameraPermissionControllerProvider.notifier).refresh();
  }

  void _onAppBackgrounded() {
    if (!mounted) return;
    ref.read(scanLifecycleControllerProvider.notifier).setAppResumed(false);
    if (_torchEnabled ||
        _detections.isNotEmpty ||
        _liveSummary != LiveStabilizer.emptySummary) {
      setState(() {
        _torchEnabled = false;
        _resetLiveState();
      });
    } else {
      _stabilizer?.reset();
    }
  }

  void _maybeAutoRequestPermission(CameraPermissionState state) {
    if (_hasAutoRequestedPermission ||
        state != CameraPermissionState.denied ||
        ref
            .read(cameraPermissionControllerProvider.notifier)
            .hasRequestedInSession) {
      return;
    }
    _hasAutoRequestedPermission = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(cameraPermissionControllerProvider.notifier)
            .requestPermission();
      }
    });
  }

  void _showMessage(String message) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _retryFeed() {
    setState(() {
      _modelError = null;
      _modelReady = false;
      _resetLiveState();
      _feedAttempt++;
    });
  }

  Future<void> _handleCapture() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    Uint8List? bytes;
    try {
      bytes = await _captureHandle.capturePhoto();
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
    if (!mounted) return;
    if (bytes == null || bytes.isEmpty) {
      _showMessage(AppLocalizations.of(context).scanCaptureError);
      return;
    }
    await _openResult(bytes, ScanSource.capture);
  }

  Future<void> _handlePickGallery() async {
    if (_isBusy) return;
    setState(() => _isBusy = true);
    final ScanLifecycleController lifecycleController = ref.read(
      scanLifecycleControllerProvider.notifier,
    );
    lifecycleController.setRouteCovered(true);
    try {
      final Result<Uint8List?, Failure> picked = await ref
          .read(galleryImagePickerProvider)
          .pickImageBytes();
      if (!mounted) return;
      await picked.when(
        success: (Uint8List? bytes) async {
          if (bytes == null) return;
          setState(() => _isBusy = false);
          await context.push(
            AppRoutes.scanResult,
            extra: StillScanInput(
              imageBytes: bytes,
              source: ScanSource.gallery,
            ),
          );
        },
        failure: (Failure _) async {
          _showMessage(AppLocalizations.of(context).scanGalleryError);
        },
      );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
        lifecycleController.setRouteCovered(false);
      }
    }
  }

  Future<void> _openResult(Uint8List bytes, ScanSource source) async {
    final ScanLifecycleController lifecycleController = ref.read(
      scanLifecycleControllerProvider.notifier,
    );
    lifecycleController.setRouteCovered(true);
    try {
      await context.push(
        AppRoutes.scanResult,
        extra: StillScanInput(imageBytes: bytes, source: source),
      );
    } finally {
      if (mounted) {
        lifecycleController.setRouteCovered(false);
      }
    }
  }

  Future<void> _openPhotoTips() async {
    final ScanLifecycleController lifecycleController = ref.read(
      scanLifecycleControllerProvider.notifier,
    );
    lifecycleController.setRouteCovered(true);
    try {
      await showPhotoTipsSheet(context);
    } finally {
      if (mounted) {
        lifecycleController.setRouteCovered(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<AppConfig> configAsync = ref.watch(appConfigProvider);
    final AsyncValue<CameraPermissionState> permissionAsync = ref.watch(
      cameraPermissionControllerProvider,
    );
    final ScanLifecycleState lifecycle = ref.watch(
      scanLifecycleControllerProvider,
    );

    if (!lifecycle.isCameraActive &&
        (_detections.isNotEmpty ||
            _liveSummary != LiveStabilizer.emptySummary ||
            _torchEnabled ||
            _modelReady)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        setState(() {
          _resetLiveState();
          _torchEnabled = false;
          _modelReady = false;
        });
      });
    }

    return configAsync.when(
      loading: () => const _LoadingView(),
      error: (Object error, StackTrace stackTrace) => _FatalErrorView(
        message: l10n.scanModelLoadError,
        retryLabel: l10n.scanRetryButton,
        onRetry: () => ref.invalidate(appConfigProvider),
      ),
      data: (AppConfig config) {
        return permissionAsync.when(
          loading: () => const _LoadingView(),
          error: (Object error, StackTrace stackTrace) =>
              CameraPermissionDeniedView(
                permissionState: CameraPermissionState.denied,
                onRequestPermission: () => ref
                    .read(cameraPermissionControllerProvider.notifier)
                    .requestPermission(),
                onOpenSettings: () => ref
                    .read(cameraPermissionControllerProvider.notifier)
                    .openSettings(),
                onPickGallery: _handlePickGallery,
              ),
          data: (CameraPermissionState permission) {
            if (permission == CameraPermissionState.denied) {
              _maybeAutoRequestPermission(permission);
            }
            if (permission != CameraPermissionState.granted) {
              return CameraPermissionDeniedView(
                permissionState: permission,
                onRequestPermission: () => ref
                    .read(cameraPermissionControllerProvider.notifier)
                    .requestPermission(),
                onOpenSettings: () => ref
                    .read(cameraPermissionControllerProvider.notifier)
                    .openSettings(),
                onPickGallery: _handlePickGallery,
              );
            }

            return _buildLiveCameraBody(
              context: context,
              l10n: l10n,
              config: config,
              lifecycle: lifecycle,
            );
          },
        );
      },
    );
  }

  Widget _buildLiveCameraBody({
    required BuildContext context,
    required AppLocalizations l10n,
    required AppConfig config,
    required ScanLifecycleState lifecycle,
  }) {
    final CameraFeedBuilder buildFeed = ref.watch(cameraFeedBuilderProvider);
    final double bottomPanelOffset =
        MediaQuery.paddingOf(context).bottom +
        AppSpacing.navHeight +
        AppSpacing.navFabRaise +
        AppSpacing.lg;

    final List<LiveDetection> visibleDetections =
        _detections
            .where((LiveDetection d) => d.score >= config.tierUncertainMin)
            .toList(growable: false)
          ..sort(
            (LiveDetection a, LiveDetection b) => b.score.compareTo(a.score),
          );

    return ColoredBox(
      color: AppColors.cameraBackdrop,
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Positioned.fill(
            key: ValueKey<int>(_feedAttempt),
            child: buildFeed(
              context,
              config: config,
              isActive: lifecycle.isCameraActive && _modelError == null,
              torchEnabled: _torchEnabled,
              captureHandle: _captureHandle,
              onDetections: (List<LiveDetection> detections) {
                if (!mounted) return;
                final ScanSummary nextSummary = _stabilizerFor(config)
                    .addFrame(detections);
                setState(() {
                  _modelReady = true;
                  _detections = detections;
                  _liveSummary = nextSummary;
                });
              },
              onModelError: (String message) {
                if (!mounted) return;
                setState(() {
                  _modelError = message;
                  _modelReady = false;
                  _resetLiveState();
                });
              },
              onModelLoaded: () {
                if (!mounted) return;
                setState(() {
                  _modelReady = true;
                  _modelError = null;
                });
              },
            ),
          ),
          const Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _GuideFramePainter()),
              ),
            ),
          ),
          if (lifecycle.isCameraActive && _modelError == null)
            Positioned.fill(
              child: DetectionBoxOverlay(
                detections: visibleDetections,
                config: config,
              ),
            ),
          if (_modelError != null)
            _FatalErrorView(
              message: l10n.scanModelLoadError,
              retryLabel: l10n.scanRetryButton,
              onRetry: _retryFeed,
            ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenPadding,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    _CameraTopPillButton(
                      icon: Icons.lightbulb_outline_rounded,
                      label: l10n.scanTipsButton,
                      onTap: _openPhotoTips,
                    ),
                    _CameraTopIconButton(
                      icon: _torchEnabled
                          ? Icons.flash_on_rounded
                          : Icons.flash_off_rounded,
                      active: _torchEnabled,
                      semanticLabel: _torchEnabled
                          ? l10n.scanTorchOn
                          : l10n.scanTorchOff,
                      onTap: () =>
                          setState(() => _torchEnabled = !_torchEnabled),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: AppSpacing.screenPadding,
            right: AppSpacing.screenPadding,
            bottom: bottomPanelOffset,
            child: _BottomLivePanel(
              l10n: l10n,
              liveSummary: _liveSummary,
              isLoading: !_modelReady && _modelError == null,
              captureEnabled:
                  lifecycle.isCameraActive &&
                  _modelError == null &&
                  _modelReady &&
                  !_isBusy,
              galleryEnabled: !_isBusy,
              onPickGallery: _handlePickGallery,
              onCapture: _handleCapture,
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraTopPillButton extends StatelessWidget {
  const _CameraTopPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: AppColors.cameraControlScrim,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    icon,
                    size: 18,
                    color: AppColors.cameraControlForeground,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    label,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.cameraControlForeground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CameraTopIconButton extends StatelessWidget {
  const _CameraTopIconButton({
    required this.icon,
    required this.active,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final bool active;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      toggled: active,
      label: semanticLabel,
      child: Material(
        color: active ? AppColors.primary : AppColors.cameraControlScrim,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: AppSpacing.minTouchTarget,
            height: AppSpacing.minTouchTarget,
            child: Tooltip(
              message: semanticLabel,
              child: Icon(
                icon,
                size: 22,
                color: active
                    ? AppColors.onPrimary
                    : AppColors.cameraControlForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomLivePanel extends StatelessWidget {
  const _BottomLivePanel({
    required this.l10n,
    required this.liveSummary,
    required this.isLoading,
    required this.captureEnabled,
    required this.galleryEnabled,
    required this.onPickGallery,
    required this.onCapture,
  });

  final AppLocalizations l10n;
  final ScanSummary liveSummary;
  final bool isLoading;
  final bool captureEnabled;
  final bool galleryEnabled;
  final VoidCallback onPickGallery;
  final VoidCallback onCapture;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _buildStatusHeader(),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: galleryEnabled ? onPickGallery : null,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                  ),
                  icon: const Icon(Icons.photo_library_rounded, size: 20),
                  label: Text(
                    l10n.scanGalleryButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: FilledButton.icon(
                  onPressed: captureEnabled ? onCapture : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(
                      AppSpacing.minTouchTarget,
                      AppSpacing.minTouchTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                  ),
                  icon: const Icon(Icons.camera_alt_rounded, size: 20),
                  label: Text(
                    l10n.scanCaptureButton,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusHeader() {
    final String? primaryClassId = liveSummary.primaryClassId;
    if (liveSummary.tier == ConfidenceTier.notDetected ||
        primaryClassId == null) {
      return Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.eco_rounded,
              size: 20,
              color: AppColors.onPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              isLoading ? l10n.scanLoadingCamera : l10n.scanGuidePrompt,
              style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }

    final bool confident = liveSummary.tier == ConfidenceTier.confident;
    final bool healthy = isHealthyClass(primaryClassId);
    final Color chipBg;
    final Color chipFg;
    final IconData icon;
    final String statusText;

    if (!confident) {
      chipBg = AppColors.amberContainer;
      chipFg = AppColors.onAmber;
      icon = Icons.help_outline_rounded;
      statusText = l10n.scanStatusUncertain;
    } else if (healthy) {
      chipBg = AppColors.primaryContainer;
      chipFg = AppColors.onPrimary;
      icon = Icons.check_circle_outline_rounded;
      statusText = l10n.scanStatusHealthy;
    } else {
      chipBg = AppColors.tomatoContainer;
      chipFg = AppColors.onTomatoContainer;
      icon = Icons.warning_amber_rounded;
      statusText = l10n.scanStatusDisease;
    }

    final int percent = ((liveSummary.primaryScore ?? 0.0) * 100).round().clamp(
      0,
      100,
    );
    final String classLabel = localizedClassName(l10n, primaryClassId);

    return Row(
      children: <Widget>[
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(color: chipBg, shape: BoxShape.circle),
          child: Icon(icon, size: 20, color: chipFg),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                l10n.scanDetectionLabel(classLabel, percent),
                style: AppTextStyles.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                statusText,
                style: AppTextStyles.caption.copyWith(color: chipFg),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuideFramePainter extends CustomPainter {
  const _GuideFramePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double frameWidth = size.width * 0.72;
    final double frameHeight = size.height * 0.34;
    final double left = (size.width - frameWidth) / 2;
    final double top = (size.height - frameHeight) * 0.38;
    final double right = left + frameWidth;
    final double bottom = top + frameHeight;
    final double radius = AppSpacing.radiusCard;
    final double corner = AppSpacing.xxl;

    final RRect rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, frameWidth, frameHeight),
      Radius.circular(radius),
    );
    final Paint subtlePaint = Paint()
      ..color = AppColors.surface.withAlpha(72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(rrect, subtlePaint);

    final Paint cornerPaint = Paint()
      ..color = AppColors.surface.withAlpha(225)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Path corners = Path()
      // Top-left bracket
      ..moveTo(left, top + corner)
      ..lineTo(left, top + radius)
      ..quadraticBezierTo(left, top, left + radius, top)
      ..lineTo(left + corner, top)
      // Top-right bracket
      ..moveTo(right - corner, top)
      ..lineTo(right - radius, top)
      ..quadraticBezierTo(right, top, right, top + radius)
      ..lineTo(right, top + corner)
      // Bottom-right bracket
      ..moveTo(right, bottom - corner)
      ..lineTo(right, bottom - radius)
      ..quadraticBezierTo(right, bottom, right - radius, bottom)
      ..lineTo(right - corner, bottom)
      // Bottom-left bracket
      ..moveTo(left + corner, bottom)
      ..lineTo(left + radius, bottom)
      ..quadraticBezierTo(left, bottom, left, bottom - radius)
      ..lineTo(left, bottom - corner);

    canvas.drawPath(corners, cornerPaint);
  }

  @override
  bool shouldRepaint(covariant _GuideFramePainter oldDelegate) => false;
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.cameraBackdrop,
      child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
    );
  }
}

class _FatalErrorView extends StatelessWidget {
  const _FatalErrorView({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xxl),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const Icon(
                    Icons.error_outline_rounded,
                    size: 40,
                    color: AppColors.tomato,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.body,
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: onRetry,
                      child: Text(retryLabel),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
