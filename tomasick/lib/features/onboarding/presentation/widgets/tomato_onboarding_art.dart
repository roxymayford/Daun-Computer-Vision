import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import 'scroll_text_reveal.dart';

/// Compact vector mark showing a tomato with stem leaf (`DESIGN.md` §2.3, §4).
class TomatoBrandMark extends StatelessWidget {
  /// Creates a [TomatoBrandMark].
  const TomatoBrandMark({
    super.key,
    this.size = 20,
    this.color = AppColors.sand,
  });

  /// Square bounding size in logical pixels.
  final double size;

  /// Foreground stroke/fill color.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _TomatoMarkPainter(color: color),
    );
  }
}

class _TomatoMarkPainter extends CustomPainter {
  const _TomatoMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final Paint stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, w * 0.09)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final Rect bodyRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.62),
      width: w * 0.72,
      height: h * 0.58,
    );
    canvas.drawOval(bodyRect, stroke);

    canvas.drawLine(
      Offset(w * 0.50, h * 0.16),
      Offset(w * 0.50, h * 0.34),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.34),
      Offset(w * 0.30, h * 0.28),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.34),
      Offset(w * 0.70, h * 0.28),
      stroke,
    );

    final Path leaflet = Path()
      ..moveTo(w * 0.52, h * 0.22)
      ..quadraticBezierTo(w * 0.78, h * 0.08, w * 0.84, h * 0.22)
      ..quadraticBezierTo(w * 0.68, h * 0.30, w * 0.52, h * 0.22)
      ..close();
    canvas.drawPath(leaflet, fill);
  }

  @override
  bool shouldRepaint(covariant _TomatoMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pinned tomato scrollytelling visual stage that transitions smoothly across
/// the three onboarding chapters as [progress] moves from `0.0` to `2.0`.
class ScrollytellingPhotoStage extends StatelessWidget {
  /// Creates a [ScrollytellingPhotoStage].
  const ScrollytellingPhotoStage({
    super.key,
    required this.l10n,
    required this.progress,
    required this.initialEntrance,
    this.bottomClearance = 96,
    this.disableAnimations = false,
  });

  static const String _heroAsset1 = 'assets/images/onboarding_hero_1.jpg';
  static const String _heroAsset2 = 'assets/images/onboarding_hero_2.jpg';
  static const String _heroAsset3 = 'assets/images/onboarding_hero_3.jpg';

  /// Localized onboarding copy for callouts, framing pills, and disclaimer.
  final AppLocalizations l10n;

  /// Continuous scroll progress in `[0.0, 2.0]`.
  final double progress;

  /// Initial mount reveal progress in `[0.0, 1.0]` for Chapter 1 callouts.
  final double initialEntrance;

  /// Bottom space reserved for the floating onboarding CTA bar.
  final double bottomClearance;

  /// Whether reduced-motion mode disables continuous transitions and motion.
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final double scanProgress = disableAnimations
        ? (progress >= 0.5 ? 1.0 : 0.0)
        : Curves.easeInOutCubic.transform(scrollWindow(progress, 0.36, 0.82));
    final double harvestBlend = disableAnimations
        ? (progress >= 1.5 ? 1.0 : 0.0)
        : Curves.easeInOut.transform(scrollWindow(progress, 1.34, 1.76));

    // Lock leafScale to 1.00 during 0.36..0.90 so hero_1 and hero_2 align 1:1.
    final double leafScale = disableAnimations
        ? 1.0
        : (1.03 -
              0.03 * scrollWindow(progress, 0.0, 0.36) +
              0.025 * scrollWindow(progress, 0.90, 1.76));
    final double harvestScale = disableAnimations
        ? 1.0
        : (1.06 - 0.06 * harvestBlend);

    final bool showHero1 = scanProgress < 0.999 && harvestBlend < 0.999;
    final bool showHero2 = scanProgress > 0.001 && harvestBlend < 0.999;
    final bool showHero3 = harvestBlend > 0.001;
    final bool showScannerBeam =
        !disableAnimations &&
        scanProgress > 0.02 &&
        scanProgress < 0.98 &&
        harvestBlend < 0.01;

    final bool showChapter1Callouts = disableAnimations
        ? progress < 0.5
        : progress < 0.42;
    final bool showChapter2Rules = disableAnimations
        ? (progress >= 0.5 && progress < 1.5)
        : (progress > 0.64 && progress < 1.42);
    final bool showChapter3Disclaimer = disableAnimations
        ? progress >= 1.5
        : progress > 1.64;

    final double hero2Opacity = (1.0 - harvestBlend).clamp(0.0, 1.0);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          if (showHero1)
            _ScaledHeroPhoto(assetPath: _heroAsset1, scale: leafScale),
          if (showHero2)
            _buildMaybeOpaque(
              opacity: hero2Opacity,
              child: ClipRect(
                clipper: _TopRevealClipper(scanProgress),
                child: _ScaledHeroPhoto(
                  assetPath: _heroAsset2,
                  scale: leafScale,
                ),
              ),
            ),
          if (showHero3)
            _buildMaybeOpaque(
              opacity: harvestBlend,
              child: _ScaledHeroPhoto(
                assetPath: _heroAsset3,
                scale: harvestScale,
              ),
            ),
          if (showScannerBeam)
            IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _ScannerBeamPainter(fraction: scanProgress),
                ),
              ),
            ),
          const _TopBackgroundBlend(),
          _BottomScrimBlend(bottomClearance: bottomClearance),
          if (showChapter1Callouts)
            _Chapter1CalloutOverlay(
              l10n: l10n,
              progress: progress,
              initialEntrance: initialEntrance,
              bottomClearance: bottomClearance,
              disableAnimations: disableAnimations,
            ),
          if (showChapter2Rules)
            _Chapter2RulesOverlay(
              l10n: l10n,
              progress: progress,
              bottomClearance: bottomClearance,
              disableAnimations: disableAnimations,
            ),
          if (showChapter3Disclaimer)
            _Chapter3DisclaimerOverlay(
              l10n: l10n,
              progress: progress,
              bottomClearance: bottomClearance,
              disableAnimations: disableAnimations,
            ),
        ],
      ),
    );
  }

  Widget _buildMaybeOpaque({required double opacity, required Widget child}) {
    if (opacity >= 0.999) {
      return child;
    }
    return Opacity(opacity: opacity.clamp(0.0, 1.0), child: child);
  }
}

class _ScaledHeroPhoto extends StatelessWidget {
  const _ScaledHeroPhoto({required this.assetPath, required this.scale});

  final String assetPath;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final Widget image = ExcludeSemantics(
      child: Image.asset(
        assetPath,
        fit: BoxFit.cover,
        alignment: Alignment.center,
        filterQuality: FilterQuality.medium,
      ),
    );
    if ((scale - 1.0).abs() < 0.0005) {
      return image;
    }
    return Transform.scale(scale: scale, child: image);
  }
}

class _TopBackgroundBlend extends StatelessWidget {
  const _TopBackgroundBlend();

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      height: 88,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                AppColors.charcoal,
                AppColors.charcoal.withAlpha(0),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomScrimBlend extends StatelessWidget {
  const _BottomScrimBlend({required this.bottomClearance});

  final double bottomClearance;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 32 + bottomClearance,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[
                Colors.transparent,
                AppColors.charcoal.withAlpha(96),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TopRevealClipper extends CustomClipper<Rect> {
  const _TopRevealClipper(this.revealFraction);

  final double revealFraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(
      0,
      0,
      size.width,
      size.height * revealFraction.clamp(0.0, 1.0),
    );
  }

  @override
  bool shouldReclip(covariant _TopRevealClipper oldClipper) =>
      oldClipper.revealFraction != revealFraction;
}

class _ScannerBeamPainter extends CustomPainter {
  const _ScannerBeamPainter({required this.fraction});

  final double fraction;

  @override
  void paint(Canvas canvas, Size size) {
    final double y = size.height * fraction.clamp(0.0, 1.0);
    final double trailTop = math.max(0.0, y - 40.0);
    final double trailHeight = y - trailTop;

    if (trailHeight > 0.5) {
      final Rect trailRect = Rect.fromLTWH(
        0,
        trailTop,
        size.width,
        trailHeight,
      );
      final Paint trailPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            AppColors.hotPink.withAlpha(0),
            AppColors.hotPink.withAlpha(76),
          ],
        ).createShader(trailRect);
      canvas.drawRect(trailRect, trailPaint);
    }

    final Paint beamPaint = Paint()
      ..color = AppColors.hotPink
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), beamPaint);

    const double margin = AppSpacing.screenPadding;
    if (size.width > margin * 2 + 28) {
      const double tick = 7.0;
      final double yTop = math.max(0.0, y - tick);
      final double yBottom = math.min(size.height, y + tick);
      canvas.drawLine(Offset(margin, yTop), Offset(margin, yBottom), beamPaint);
      canvas.drawLine(
        Offset(size.width - margin, yTop),
        Offset(size.width - margin, yBottom),
        beamPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScannerBeamPainter oldDelegate) =>
      oldDelegate.fraction != fraction;
}

class _Chapter1CalloutOverlay extends StatelessWidget {
  const _Chapter1CalloutOverlay({
    required this.l10n,
    required this.progress,
    required this.initialEntrance,
    required this.bottomClearance,
    required this.disableAnimations,
  });

  final AppLocalizations l10n;
  final double progress;
  final double initialEntrance;
  final double bottomClearance;
  final bool disableAnimations;

  double _chipVisibility(int index, double exitT) {
    if (disableAnimations) return 1.0;
    final double start = (0.16 * (index + 1)).clamp(0.0, 0.75);
    final double end = math.min(1.0, start + 0.35);
    final double entryT = Curves.easeOut.transform(
      scrollWindow(initialEntrance, start, end),
    );
    return (entryT * (1.0 - exitT)).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final double exitT = disableAnimations
        ? 0.0
        : Curves.easeIn.transform(scrollWindow(progress, 0.24, 0.42));

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;
        final double availableH = math.max(180, h - bottomClearance);

        const List<double> parallaxDrifts = <double>[-10.0, -16.0, -22.0];
        final List<
          ({String label, Color dot, Offset base, Offset target, double angle})
        >
        seeds =
            <
              ({
                String label,
                Color dot,
                Offset base,
                Offset target,
                double angle,
              })
            >[
              (
                label: l10n.onboardingCalloutHealthy,
                dot: AppColors.sand,
                base: Offset(w * 0.06, availableH * 0.14),
                target: Offset(w * 0.46, availableH * 0.56),
                angle: -0.06,
              ),
              (
                label: l10n.onboardingCalloutEarlyBlight,
                dot: AppColors.sand.withAlpha(0xB8),
                base: Offset(w * 0.45, availableH * 0.24),
                target: Offset(w * 0.62, availableH * 0.62),
                angle: 0.05,
              ),
              (
                label: l10n.onboardingCalloutLateBlight,
                dot: AppColors.hotPink,
                base: Offset(w * 0.08, availableH * 0.46),
                target: Offset(w * 0.36, availableH * 0.78),
                angle: -0.04,
              ),
            ];

        final List<_CalloutSpec> callouts = <_CalloutSpec>[
          for (int i = 0; i < seeds.length; i++)
            () {
              final double vis = _chipVisibility(i, exitT);
              final double entryShift = disableAnimations
                  ? 0.0
                  : (1.0 -
                            Curves.easeOut.transform(
                              scrollWindow(
                                initialEntrance,
                                (0.16 * (i + 1)).clamp(0.0, 0.75),
                                math.min(
                                  1.0,
                                  (0.16 * (i + 1)).clamp(0.0, 0.75) + 0.35,
                                ),
                              ),
                            )) *
                        8.0;
              final double exitShift = exitT * parallaxDrifts[i];
              return _CalloutSpec(
                label: seeds[i].label,
                dotColor: seeds[i].dot,
                chipOffset: Offset(
                  seeds[i].base.dx,
                  seeds[i].base.dy + entryShift + exitShift,
                ),
                targetPoint: seeds[i].target,
                angleRad: seeds[i].angle,
                visibility: vis,
              );
            }(),
        ];

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            RepaintBoundary(
              child: CustomPaint(
                painter: _PhotoCalloutLeaderPainter(
                  callouts: callouts,
                  containerWidth: w,
                ),
              ),
            ),
            for (final _CalloutSpec spec in callouts)
              _CalloutChipItem(spec: spec, containerWidth: w),
          ],
        );
      },
    );
  }
}

class _CalloutSpec {
  const _CalloutSpec({
    required this.label,
    required this.dotColor,
    required this.chipOffset,
    required this.targetPoint,
    required this.angleRad,
    required this.visibility,
  });

  final String label;
  final Color dotColor;
  final Offset chipOffset;
  final Offset targetPoint;
  final double angleRad;
  final double visibility;
}

class _CalloutChipItem extends StatelessWidget {
  const _CalloutChipItem({required this.spec, required this.containerWidth});

  final _CalloutSpec spec;
  final double containerWidth;

  @override
  Widget build(BuildContext context) {
    final Widget chip = Transform.rotate(
      angle: spec.angleRad,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: containerWidth * 0.48),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: AppColors.charcoal,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(color: AppColors.sand.withAlpha(0x47)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.charcoal.withAlpha(0x99),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: AppSpacing.sm,
                height: AppSpacing.sm,
                decoration: BoxDecoration(
                  color: spec.dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  spec.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.sand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Positioned(
      left: spec.chipOffset.dx,
      top: spec.chipOffset.dy,
      child: spec.visibility >= 0.999
          ? chip
          : Opacity(opacity: spec.visibility, child: chip),
    );
  }
}

class _PhotoCalloutLeaderPainter extends CustomPainter {
  const _PhotoCalloutLeaderPainter({
    required this.callouts,
    required this.containerWidth,
  });

  final List<_CalloutSpec> callouts;
  final double containerWidth;

  @override
  void paint(Canvas canvas, Size size) {
    for (final _CalloutSpec spec in callouts) {
      if (spec.visibility <= 0.01) continue;
      final double alphaScale = spec.visibility;
      final Paint haloPaint = Paint()
        ..color = AppColors.charcoal.withAlpha((90 * alphaScale).round())
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final Paint linePaint = Paint()
        ..color = AppColors.sand.withAlpha((235 * alphaScale).round())
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final Offset start = Offset(
        spec.chipOffset.dx + math.min(containerWidth * 0.16, 56),
        spec.chipOffset.dy + 20,
      );
      _drawDashedLine(canvas, start, spec.targetPoint, haloPaint);
      _drawDashedLine(canvas, start, spec.targetPoint, linePaint);

      canvas.drawCircle(
        spec.targetPoint,
        7.5,
        Paint()
          ..color = AppColors.charcoal.withAlpha((70 * alphaScale).round()),
      );
      canvas.drawCircle(
        spec.targetPoint,
        6.5,
        Paint()..color = AppColors.sand.withAlpha((255 * alphaScale).round()),
      );
      canvas.drawCircle(
        spec.targetPoint,
        4.2,
        Paint()..color = spec.dotColor.withAlpha((255 * alphaScale).round()),
      );
    }
  }

  void _drawDashedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final Offset delta = end - start;
    final double dist = delta.distance;
    if (dist <= 0) return;
    final Offset unit = delta / dist;
    const double dash = 5;
    const double gap = 4;
    double traveled = 0;
    while (traveled < dist) {
      final double segEnd = math.min(dist, traveled + dash);
      canvas.drawLine(start + unit * traveled, start + unit * segEnd, paint);
      traveled += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _PhotoCalloutLeaderPainter oldDelegate) =>
      oldDelegate.callouts != callouts ||
      oldDelegate.containerWidth != containerWidth;
}

class _Chapter2RulesOverlay extends StatelessWidget {
  const _Chapter2RulesOverlay({
    required this.l10n,
    required this.progress,
    required this.bottomClearance,
    required this.disableAnimations,
  });

  final AppLocalizations l10n;
  final double progress;
  final double bottomClearance;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final double exitT = disableAnimations
        ? 0.0
        : Curves.easeIn.transform(scrollWindow(progress, 1.24, 1.40));

    final List<({IconData icon, String label, double start, double end})>
    rules = <({IconData icon, String label, double start, double end})>[
      (
        icon: Icons.crop_free_rounded,
        label: l10n.onboardingSlide2RuleFrame,
        start: 0.66,
        end: 0.80,
      ),
      (
        icon: Icons.center_focus_strong_rounded,
        label: l10n.onboardingSlide2RuleDistance,
        start: 0.72,
        end: 0.86,
      ),
      (
        icon: Icons.wb_sunny_outlined,
        label: l10n.onboardingSlide2RuleLight,
        start: 0.78,
        end: 0.92,
      ),
    ];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.md,
        AppSpacing.screenPadding,
        bottomClearance + AppSpacing.md,
      ),
      child: Align(
        alignment: Alignment.topLeft,
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final ({IconData icon, String label, double start, double end})
                rule
                in rules)
              _buildAnimatedRulePill(
                icon: rule.icon,
                label: rule.label,
                start: rule.start,
                end: rule.end,
                exitT: exitT,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedRulePill({
    required IconData icon,
    required String label,
    required double start,
    required double end,
    required double exitT,
  }) {
    if (disableAnimations) {
      return _RulePill(icon: icon, label: label);
    }
    final double enterT = Curves.easeOutCubic.transform(
      scrollWindow(progress, start, end),
    );
    final double opacity = (enterT * (1.0 - exitT)).clamp(0.0, 1.0);
    final double dy = (1.0 - enterT) * 14.0 - exitT * 16.0;
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, dy),
        child: _RulePill(icon: icon, label: label),
      ),
    );
  }
}

class _RulePill extends StatelessWidget {
  const _RulePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.sand.withAlpha(0x47)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.charcoal.withAlpha(0x99),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.sand),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.sand,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chapter3DisclaimerOverlay extends StatelessWidget {
  const _Chapter3DisclaimerOverlay({
    required this.l10n,
    required this.progress,
    required this.bottomClearance,
    required this.disableAnimations,
  });

  final AppLocalizations l10n;
  final double progress;
  final double bottomClearance;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final double enterT = disableAnimations
        ? 1.0
        : Curves.easeOutCubic.transform(scrollWindow(progress, 1.66, 1.92));
    final double dy = disableAnimations ? 0.0 : (1.0 - enterT) * 24.0;
    final double scale = disableAnimations ? 1.0 : (0.97 + 0.03 * enterT);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double availableH = math.max(
          120,
          constraints.maxHeight - bottomClearance,
        );
        final bool isCompact = availableH < 220;
        final double outerVertical = isCompact ? AppSpacing.sm : AppSpacing.lg;
        final double cardPadding = isCompact ? AppSpacing.lg : AppSpacing.xl;

        final Widget card = Container(
          padding: EdgeInsets.all(cardPadding),
          decoration: BoxDecoration(
            color: AppColors.charcoal,
            borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            border: Border.all(color: AppColors.sand.withAlpha(0x47)),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.charcoal.withAlpha(0x99),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.info_outline_rounded,
                size: 22,
                color: AppColors.sand,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      l10n.onboardingDisclaimerCardTitle,
                      style: AppTextStyles.title.copyWith(
                        color: AppColors.sand,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      l10n.onboardingDisclaimerCardBody,
                      style: AppTextStyles.body.copyWith(color: AppColors.sand),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

        final Widget animatedCard = enterT >= 0.999
            ? card
            : Opacity(
                opacity: enterT.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Transform.scale(scale: scale, child: card),
                ),
              );

        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            outerVertical,
            AppSpacing.screenPadding,
            bottomClearance + outerVertical,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: animatedCard,
            ),
          ),
        );
      },
    );
  }
}
