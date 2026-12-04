import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Compact vector mark showing a tomato with stem leaf (`DESIGN.md` §2.3, §4).
class TomatoBrandMark extends StatelessWidget {
  /// Creates a [TomatoBrandMark].
  const TomatoBrandMark({
    super.key,
    this.size = 20,
    this.color = AppColors.onPrimary,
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

    // Oblate tomato fruit outline.
    final Rect bodyRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.62),
      width: w * 0.72,
      height: h * 0.58,
    );
    canvas.drawOval(bodyRect, stroke);

    // Stem and five-point calyx.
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

    // Small leaflet beside stem.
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

/// Slide 1 hero showing only tomato plant, leaves, fruits, and staggered callouts.
class TomatoSlide1Hero extends StatefulWidget {
  /// Creates [TomatoSlide1Hero].
  const TomatoSlide1Hero({super.key, required this.l10n});

  /// Localized callout strings.
  final AppLocalizations l10n;

  @override
  State<TomatoSlide1Hero> createState() => _TomatoSlide1HeroState();
}

class _TomatoSlide1HeroState extends State<TomatoSlide1Hero>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    // Stagger: initial hero + 80 ms per chip (`DESIGN.md` §3.4).
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    )..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Animation<double> _calloutProgress(int index) {
    final double start = (0.16 * (index + 1)).clamp(0.0, 0.75);
    final double end = math.min(1.0, start + 0.35);
    return CurvedAnimation(
      parent: _controller,
      curve: Interval(start, end, curve: Curves.easeOut),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final AppLocalizations l10n = widget.l10n;

    return Container(
      height: 292,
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
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double w = constraints.maxWidth;
          final double h = constraints.maxHeight;

          final List<_CalloutSpec> callouts = <_CalloutSpec>[
            _CalloutSpec(
              label: l10n.onboardingCalloutHealthy,
              dotColor: AppColors.primary,
              chipOffset: Offset(w * 0.06, h * 0.14),
              targetPoint: Offset(w * 0.38, h * 0.36),
              angleRad: -0.07,
              progress: disableAnimations ? null : _calloutProgress(0),
            ),
            _CalloutSpec(
              label: l10n.onboardingCalloutEarlyBlight,
              dotColor: AppColors.amber,
              chipOffset: Offset(w * 0.44, h * 0.25),
              targetPoint: Offset(w * 0.62, h * 0.50),
              angleRad: 0.06,
              progress: disableAnimations ? null : _calloutProgress(1),
            ),
            _CalloutSpec(
              label: l10n.onboardingCalloutLateBlight,
              dotColor: AppColors.tomato,
              chipOffset: Offset(w * 0.07, h * 0.47),
              targetPoint: Offset(w * 0.34, h * 0.61),
              angleRad: -0.05,
              progress: disableAnimations ? null : _calloutProgress(2),
            ),
          ];

          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              RepaintBoundary(
                child: CustomPaint(
                  painter: _TomatoPlantCutoutPainter(
                    callouts: callouts,
                    drawFloatingLeaves: true,
                  ),
                ),
              ),
              for (final _CalloutSpec spec in callouts)
                _AnimatedCalloutChip(spec: spec, containerWidth: w),
            ],
          );
        },
      ),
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
    required this.progress,
  });

  final String label;
  final Color dotColor;
  final Offset chipOffset;
  final Offset targetPoint;
  final double angleRad;
  final Animation<double>? progress;
}

class _AnimatedCalloutChip extends StatelessWidget {
  const _AnimatedCalloutChip({
    required this.spec,
    required this.containerWidth,
  });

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
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            boxShadow: const <BoxShadow>[
              BoxShadow(
                color: AppColors.navShadow,
                blurRadius: 10,
                offset: Offset(0, 3),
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
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final Animation<double>? anim = spec.progress;
    return Positioned(
      left: spec.chipOffset.dx,
      top: spec.chipOffset.dy,
      child: anim == null
          ? chip
          : AnimatedBuilder(
              animation: anim,
              builder: (BuildContext context, Widget? child) {
                final double t = anim.value;
                return Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, (1.0 - t) * 8),
                    child: child,
                  ),
                );
              },
              child: chip,
            ),
    );
  }
}

class _TomatoPlantCutoutPainter extends CustomPainter {
  const _TomatoPlantCutoutPainter({
    required this.callouts,
    required this.drawFloatingLeaves,
  });

  final List<_CalloutSpec> callouts;
  final bool drawFloatingLeaves;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Soft organic lime halo behind tomato plant.
    final Paint haloPaint = Paint()
      ..color = AppColors.primaryContainer.withAlpha(110)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w * 0.56, h * 0.68), h * 0.42, haloPaint);

    // Floating serrated tomato leaves at upper right corner (DESIGN.md §2.1).
    if (drawFloatingLeaves) {
      _drawTomatoLeaf(
        canvas,
        center: Offset(w * 0.84, h * 0.14),
        length: 44,
        angleRad: 0.45,
        fillColor: AppColors.primaryContainer,
        veinColor: AppColors.onPrimary.withAlpha(110),
      );
      _drawTomatoLeaf(
        canvas,
        center: Offset(w * 0.92, h * 0.27),
        length: 34,
        angleRad: 0.92,
        fillColor: AppColors.primary.withAlpha(200),
        veinColor: AppColors.onPrimary.withAlpha(120),
      );
      _drawTomatoLeaf(
        canvas,
        center: Offset(w * 0.74, h * 0.08),
        length: 28,
        angleRad: -0.25,
        fillColor: AppColors.primary.withAlpha(155),
        veinColor: AppColors.onPrimary.withAlpha(90),
      );
    }

    // Main tomato stem extending down through the bottom edge.
    final Paint stemPaint = Paint()
      ..color = AppColors.onPrimary.withAlpha(180)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final Path stem = Path()
      ..moveTo(w * 0.50, h * 1.04)
      ..quadraticBezierTo(w * 0.49, h * 0.72, w * 0.52, h * 0.34);
    canvas.drawPath(stem, stemPaint);

    // Leaflets radiating off the tomato stem.
    _drawTomatoLeaf(
      canvas,
      center: Offset(w * 0.38, h * 0.38),
      length: 78,
      angleRad: -0.65,
      fillColor: AppColors.primary,
      veinColor: AppColors.onPrimary.withAlpha(140),
    );
    _drawTomatoLeaf(
      canvas,
      center: Offset(w * 0.64, h * 0.50),
      length: 84,
      angleRad: 0.52,
      fillColor: AppColors.primaryContainer,
      veinColor: AppColors.onPrimary.withAlpha(140),
      lesionColor: AppColors.amber.withAlpha(210),
      lesionCenterOffset: const Offset(4, -6),
    );
    _drawTomatoLeaf(
      canvas,
      center: Offset(w * 0.33, h * 0.64),
      length: 80,
      angleRad: -1.12,
      fillColor: AppColors.primary.withAlpha(225),
      veinColor: AppColors.onPrimary.withAlpha(140),
      lesionColor: AppColors.tomato.withAlpha(190),
      lesionCenterOffset: const Offset(-6, -10),
    );

    // Ripening green tomato & ripe red tomato near the bottom stem.
    _drawTomatoFruit(
      canvas,
      center: Offset(w * 0.67, h * 0.86),
      radius: h * 0.14,
      fruitColor: AppColors.primaryContainer,
      highlightColor: AppColors.surface.withAlpha(140),
      calyxColor: AppColors.onPrimary,
    );
    _drawTomatoFruit(
      canvas,
      center: Offset(w * 0.49, h * 0.89),
      radius: h * 0.17,
      fruitColor: AppColors.tomato,
      highlightColor: AppColors.tomatoContainer.withAlpha(150),
      calyxColor: AppColors.onPrimary,
    );

    // Dashed leader lines and target dots for each callout.
    final Paint dashPaint = Paint()
      ..color = AppColors.inkFaint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    for (final _CalloutSpec spec in callouts) {
      final Offset start = spec.chipOffset + const Offset(44, 18);
      _drawDashedLine(canvas, start, spec.targetPoint, dashPaint);
      canvas.drawCircle(
        spec.targetPoint,
        5,
        Paint()..color = AppColors.surface,
      );
      canvas.drawCircle(spec.targetPoint, 3.5, Paint()..color = spec.dotColor);
    }
  }

  void _drawTomatoLeaf(
    Canvas canvas, {
    required Offset center,
    required double length,
    required double angleRad,
    required Color fillColor,
    required Color veinColor,
    Color? lesionColor,
    Offset? lesionCenterOffset,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angleRad);

    final double halfW = length * 0.36;
    final double halfH = length * 0.5;
    final Path path = Path()
      ..moveTo(0, -halfH)
      ..quadraticBezierTo(halfW * 0.9, -halfH * 0.55, halfW, -halfH * 0.1)
      ..lineTo(halfW * 0.72, halfH * 0.05)
      ..quadraticBezierTo(halfW * 1.05, halfH * 0.48, halfW * 0.45, halfH * 0.9)
      ..quadraticBezierTo(0, halfH * 1.05, -halfW * 0.45, halfH * 0.9)
      ..quadraticBezierTo(
        -halfW * 1.05,
        halfH * 0.48,
        -halfW * 0.72,
        halfH * 0.05,
      )
      ..lineTo(-halfW, -halfH * 0.1)
      ..quadraticBezierTo(-halfW * 0.9, -halfH * 0.55, 0, -halfH)
      ..close();

    canvas.drawPath(path, Paint()..color = fillColor);

    if (lesionColor != null) {
      final Offset spot = lesionCenterOffset ?? Offset.zero;
      canvas.drawCircle(spot, length * 0.12, Paint()..color = lesionColor);
    }

    final Paint vein = Paint()
      ..color = veinColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, -halfH * 0.72), Offset(0, halfH * 0.95), vein);
    canvas.drawLine(
      Offset(0, halfH * 0.15),
      Offset(-halfW * 0.5, -halfH * 0.18),
      vein,
    );
    canvas.drawLine(
      Offset(0, halfH * 0.35),
      Offset(halfW * 0.52, halfH * 0.02),
      vein,
    );
    canvas.restore();
  }

  void _drawTomatoFruit(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color fruitColor,
    required Color highlightColor,
    required Color calyxColor,
  }) {
    final Rect oval = Rect.fromCenter(
      center: center,
      width: radius * 2.15,
      height: radius * 1.85,
    );
    canvas.drawOval(oval, Paint()..color = fruitColor);

    // Subtle specular curve.
    canvas.drawOval(
      Rect.fromCenter(
        center: center + Offset(-radius * 0.36, -radius * 0.28),
        width: radius * 0.42,
        height: radius * 0.26,
      ),
      Paint()..color = highlightColor,
    );

    // Calyx crown on top of the tomato fruit.
    final Paint calyx = Paint()
      ..color = calyxColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final Offset top = center + Offset(0, -radius * 0.78);
    canvas.drawLine(top, top + Offset(-radius * 0.35, -radius * 0.16), calyx);
    canvas.drawLine(top, top + Offset(radius * 0.35, -radius * 0.16), calyx);
    canvas.drawLine(top, top + Offset(0, -radius * 0.28), calyx);
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final double totalDist = (b - a).distance;
    if (totalDist < 1) return;
    const double dashLen = 4;
    const double gapLen = 4;
    final Offset dir = (b - a) / totalDist;
    double progress = 0;
    while (progress < totalDist) {
      final double end = math.min(totalDist, progress + dashLen);
      canvas.drawLine(a + dir * progress, a + dir * end, paint);
      progress += dashLen + gapLen;
    }
  }

  @override
  bool shouldRepaint(covariant _TomatoPlantCutoutPainter oldDelegate) => false;
}

/// Slide 2 hero showing proper tomato-leaf framing inside corner brackets.
class TomatoSlide2Hero extends StatelessWidget {
  /// Creates [TomatoSlide2Hero].
  const TomatoSlide2Hero({super.key, required this.l10n});

  /// Localized photography rule labels.
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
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
          SizedBox(
            height: 132,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(painter: _FramedTomatoLeafPainter()),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: <Widget>[
              _RulePill(
                icon: Icons.crop_free_rounded,
                label: l10n.onboardingSlide2RuleFrame,
              ),
              _RulePill(
                icon: Icons.center_focus_strong_rounded,
                label: l10n.onboardingSlide2RuleDistance,
              ),
              _RulePill(
                icon: Icons.wb_sunny_outlined,
                label: l10n.onboardingSlide2RuleLight,
              ),
            ],
          ),
        ],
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
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.onPrimary),
          const SizedBox(width: AppSpacing.xs),
          Flexible(
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FramedTomatoLeafPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final RRect bg = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.14, h * 0.06, w * 0.72, h * 0.88),
      const Radius.circular(AppSpacing.radiusSmallCard),
    );
    canvas.drawRRect(
      bg,
      Paint()..color = AppColors.primaryContainer.withAlpha(90),
    );

    // Centered single tomato leaflet.
    final Paint leafPaint = Paint()..color = AppColors.primary;
    final Path leaf = Path()
      ..moveTo(w * 0.50, h * 0.16)
      ..quadraticBezierTo(w * 0.64, h * 0.28, w * 0.68, h * 0.46)
      ..lineTo(w * 0.62, h * 0.50)
      ..quadraticBezierTo(w * 0.68, h * 0.68, w * 0.58, h * 0.80)
      ..quadraticBezierTo(w * 0.50, h * 0.84, w * 0.42, h * 0.80)
      ..quadraticBezierTo(w * 0.32, h * 0.68, w * 0.38, h * 0.50)
      ..lineTo(w * 0.32, h * 0.46)
      ..quadraticBezierTo(w * 0.36, h * 0.28, w * 0.50, h * 0.16)
      ..close();
    canvas.drawPath(leaf, leafPaint);

    final Paint vein = Paint()
      ..color = AppColors.onPrimary.withAlpha(150)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(w * 0.50, h * 0.24),
      Offset(w * 0.50, h * 0.84),
      vein,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.46),
      Offset(w * 0.40, h * 0.36),
      vein,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.60),
      Offset(w * 0.60, h * 0.50),
      vein,
    );

    // Corner brackets illustrating target leaf frame.
    final Paint bracket = Paint()
      ..color = AppColors.onPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    final double l = w * 0.24;
    final double r = w * 0.76;
    final double t = h * 0.12;
    final double b = h * 0.88;
    const double len = 16;

    canvas.drawPath(
      Path()
        ..moveTo(l, t + len)
        ..lineTo(l, t)
        ..lineTo(l + len, t)
        ..moveTo(r - len, t)
        ..lineTo(r, t)
        ..lineTo(r, t + len)
        ..moveTo(r, b - len)
        ..lineTo(r, b)
        ..lineTo(r - len, b)
        ..moveTo(l + len, b)
        ..lineTo(l, b)
        ..lineTo(l, b - len),
      bracket,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Slide 3 hero featuring a clear disclaimer card and tomato-leaf emblem.
class TomatoSlide3Hero extends StatelessWidget {
  /// Creates [TomatoSlide3Hero].
  const TomatoSlide3Hero({super.key, required this.l10n});

  /// Localized disclaimer strings.
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: TomatoBrandMark(size: 36, color: AppColors.onPrimary),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.amberContainer,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.info_outline_rounded,
                  size: 22,
                  color: AppColors.onAmber,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.onboardingDisclaimerCardTitle,
                        style: AppTextStyles.title.copyWith(
                          color: AppColors.onAmber,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.onboardingDisclaimerCardBody,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.onAmber,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
