import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/live_detection.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Draws all detections `>= tierUncertainMin` with semantic colors and
/// localized Indonesian labels on top-3 boxes (`DESIGN.md` §2.2, §3.1, §4, §7).
class DetectionBoxOverlay extends StatelessWidget {
  /// Creates a [DetectionBoxOverlay].
  const DetectionBoxOverlay({
    super.key,
    required this.detections,
    required this.config,
  });

  /// Live detections for the current frame.
  final List<LiveDetection> detections;

  /// Runtime thresholds from `app_config.json`.
  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final TextScaler textScaler = MediaQuery.textScalerOf(context);

    final List<LiveDetection> visible =
        detections
            .where((LiveDetection d) => d.score >= config.tierUncertainMin)
            .toList(growable: false)
          ..sort(
            (LiveDetection a, LiveDetection b) => b.score.compareTo(a.score),
          );

    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _DetectionBoxPainter(
            detections: visible,
            config: config,
            l10n: l10n,
            textScaler: textScaler,
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

class _DetectionBoxPainter extends CustomPainter {
  _DetectionBoxPainter({
    required this.detections,
    required this.config,
    required this.l10n,
    required this.textScaler,
  });

  final List<LiveDetection> detections;
  final AppConfig config;
  final AppLocalizations l10n;
  final TextScaler textScaler;

  @override
  void paint(Canvas canvas, Size size) {
    if (detections.isEmpty || size.isEmpty) return;

    // Draw lower-ranked boxes first so top-3 boxes and labels sit clearly on top.
    for (int i = detections.length - 1; i >= 0; i--) {
      final LiveDetection detection = detections[i];
      final bool showLabel = i < 3;
      final _BoxColors palette = _colorsFor(detection);

      final Rect rect = Rect.fromLTRB(
        detection.box.left * size.width,
        detection.box.top * size.height,
        detection.box.right * size.width,
        detection.box.bottom * size.height,
      );
      if (rect.width <= 1 || rect.height <= 1) continue;

      final Paint strokePaint = Paint()
        ..color = palette.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = showLabel
            ? AppSpacing.boxStrokeMajor
            : AppSpacing.boxStrokeMinor;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect,
          const Radius.circular(AppSpacing.radiusBox),
        ),
        strokePaint,
      );

      if (showLabel) {
        _paintLabelChip(canvas, size, rect, detection, palette);
      }
    }
  }

  void _paintLabelChip(
    Canvas canvas,
    Size canvasSize,
    Rect boxRect,
    LiveDetection detection,
    _BoxColors palette,
  ) {
    final int percent = (detection.score * 100).round().clamp(0, 100);
    final String labelText = l10n.scanDetectionLabel(
      localizedClassName(l10n, detection.classId),
      percent,
    );

    final TextPainter textPainter = TextPainter(
      text: TextSpan(
        text: labelText,
        style: AppTextStyles.caption.copyWith(
          color: palette.foreground,
          fontWeight: FontWeight.w700,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout(maxWidth: math.max(80.0, canvasSize.width - 24));

    const double padH = 10;
    const double padV = 4;
    final double chipWidth = textPainter.width + padH * 2;
    final double chipHeight = textPainter.height + padV * 2;

    final double rawLeft = boxRect.left;
    final double chipLeft = rawLeft.clamp(
      AppSpacing.sm,
      math.max(AppSpacing.sm, canvasSize.width - chipWidth - AppSpacing.sm),
    );
    final double preferredTop = boxRect.top - chipHeight - 4;
    final double chipTop = preferredTop >= AppSpacing.sm
        ? preferredTop
        : math.min(
            boxRect.top + 4,
            math.max(
              AppSpacing.sm,
              canvasSize.height - chipHeight - AppSpacing.sm,
            ),
          );

    final RRect chipRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(chipLeft, chipTop, chipWidth, chipHeight),
      const Radius.circular(AppSpacing.radiusPill),
    );
    canvas.drawRRect(chipRRect, Paint()..color = palette.border);
    textPainter.paint(canvas, Offset(chipLeft + padH, chipTop + padV));
  }

  _BoxColors _colorsFor(LiveDetection detection) {
    if (detection.score < config.tierConfidentMin) {
      return const _BoxColors(
        border: AppColors.amber,
        foreground: AppColors.onAmber,
      );
    }
    if (isHealthyClass(detection.classId)) {
      return const _BoxColors(
        border: AppColors.healthy,
        foreground: AppColors.onHealthy,
      );
    }
    return const _BoxColors(
      border: AppColors.tomato,
      foreground: AppColors.onTomato,
    );
  }

  @override
  bool shouldRepaint(covariant _DetectionBoxPainter oldDelegate) {
    return oldDelegate.detections != detections ||
        oldDelegate.config != config ||
        oldDelegate.textScaler != textScaler;
  }
}

class _BoxColors {
  const _BoxColors({required this.border, required this.foreground});

  final Color border;
  final Color foreground;
}
