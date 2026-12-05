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

class _PhotoHeroBackdrop extends StatelessWidget {
  const _PhotoHeroBackdrop({
    required this.assetPath,
    required this.bottomClearance,
  });

  final String assetPath;
  final double bottomClearance;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        ExcludeSemantics(
          child: Image.asset(
            assetPath,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
          ),
        ),
        Positioned(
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
                    AppColors.background,
                    AppColors.background.withAlpha(0),
                  ],
                ),
              ),
            ),
          ),
        ),
        Positioned(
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
                    AppColors.cameraBackdrop.withAlpha(96),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Slide 1 hero showing a real tomato plant photograph and staggered callout chips.
class TomatoSlide1Hero extends StatefulWidget {
  /// Creates [TomatoSlide1Hero].
  const TomatoSlide1Hero({
    super.key,
    required this.l10n,
    this.bottomClearance = 96,
  });

  /// Localized callout strings.
  final AppLocalizations l10n;

  /// Bottom space reserved for the floating onboarding CTA bar.
  final double bottomClearance;

  @override
  State<TomatoSlide1Hero> createState() => _TomatoSlide1HeroState();
}

class _TomatoSlide1HeroState extends State<TomatoSlide1Hero>
    with SingleTickerProviderStateMixin {
  static const String _heroAsset = 'assets/images/onboarding_hero_1.jpg';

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

    return ClipRect(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double w = constraints.maxWidth;
          final double h = constraints.maxHeight;
          final double availableH = math.max(180, h - widget.bottomClearance);

          final List<_CalloutSpec> callouts = <_CalloutSpec>[
            _CalloutSpec(
              label: l10n.onboardingCalloutHealthy,
              dotColor: AppColors.primary,
              chipOffset: Offset(w * 0.06, availableH * 0.14),
              targetPoint: Offset(w * 0.46, availableH * 0.56),
              angleRad: -0.06,
              progress: disableAnimations ? null : _calloutProgress(0),
            ),
            _CalloutSpec(
              label: l10n.onboardingCalloutEarlyBlight,
              dotColor: AppColors.amber,
              chipOffset: Offset(w * 0.45, availableH * 0.24),
              targetPoint: Offset(w * 0.62, availableH * 0.62),
              angleRad: 0.05,
              progress: disableAnimations ? null : _calloutProgress(1),
            ),
            _CalloutSpec(
              label: l10n.onboardingCalloutLateBlight,
              dotColor: AppColors.tomato,
              chipOffset: Offset(w * 0.08, availableH * 0.46),
              targetPoint: Offset(w * 0.36, availableH * 0.78),
              angleRad: -0.04,
              progress: disableAnimations ? null : _calloutProgress(2),
            ),
          ];

          return Stack(
            fit: StackFit.expand,
            children: <Widget>[
              _PhotoHeroBackdrop(
                assetPath: _heroAsset,
                bottomClearance: widget.bottomClearance,
              ),
              RepaintBoundary(
                child: CustomPaint(
                  painter: _PhotoCalloutLeaderPainter(
                    callouts: callouts,
                    containerWidth: w,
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
                blurRadius: 12,
                offset: Offset(0, 4),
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

class _PhotoCalloutLeaderPainter extends CustomPainter {
  const _PhotoCalloutLeaderPainter({
    required this.callouts,
    required this.containerWidth,
  });

  final List<_CalloutSpec> callouts;
  final double containerWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint haloPaint = Paint()
      ..color = AppColors.cameraBackdrop.withAlpha(90)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final Paint linePaint = Paint()
      ..color = AppColors.surface.withAlpha(235)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final _CalloutSpec spec in callouts) {
      final Offset start = Offset(
        spec.chipOffset.dx + math.min(containerWidth * 0.16, 56),
        spec.chipOffset.dy + 20,
      );
      _drawDashedLine(canvas, start, spec.targetPoint, haloPaint);
      _drawDashedLine(canvas, start, spec.targetPoint, linePaint);

      canvas.drawCircle(
        spec.targetPoint,
        7.5,
        Paint()..color = AppColors.cameraBackdrop.withAlpha(70),
      );
      canvas.drawCircle(
        spec.targetPoint,
        6.5,
        Paint()..color = AppColors.surface,
      );
      canvas.drawCircle(spec.targetPoint, 4.2, Paint()..color = spec.dotColor);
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

/// Slide 2 hero featuring a real live-detected tomato leaf photo and rule pills.
class TomatoSlide2Hero extends StatelessWidget {
  /// Creates [TomatoSlide2Hero].
  const TomatoSlide2Hero({
    super.key,
    required this.l10n,
    this.bottomClearance = 96,
  });

  static const String _heroAsset = 'assets/images/onboarding_hero_2.jpg';

  /// Localized framing rules.
  final AppLocalizations l10n;

  /// Bottom space reserved for the floating onboarding CTA bar.
  final double bottomClearance;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        _PhotoHeroBackdrop(
          assetPath: _heroAsset,
          bottomClearance: bottomClearance,
        ),
        Padding(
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
          ),
        ),
      ],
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.navShadow,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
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

/// Slide 3 hero featuring a real tomato vine photograph and high-contrast disclaimer card.
class TomatoSlide3Hero extends StatelessWidget {
  /// Creates [TomatoSlide3Hero].
  const TomatoSlide3Hero({
    super.key,
    required this.l10n,
    this.bottomClearance = 96,
  });

  static const String _heroAsset = 'assets/images/onboarding_hero_3.jpg';

  /// Localized disclaimer strings.
  final AppLocalizations l10n;

  /// Bottom space reserved for the floating onboarding CTA bar.
  final double bottomClearance;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        _PhotoHeroBackdrop(
          assetPath: _heroAsset,
          bottomClearance: bottomClearance,
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            bottomClearance + AppSpacing.lg,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.amberContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: AppColors.navShadow,
                    blurRadius: 16,
                    offset: Offset(0, 6),
                  ),
                ],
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
                      mainAxisSize: MainAxisSize.min,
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
          ),
        ),
      ],
    );
  }
}
