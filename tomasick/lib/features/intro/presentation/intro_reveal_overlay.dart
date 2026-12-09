import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/widgets/app_logo_mark.dart';

/// Startup overlay displaying an expanding hero reveal from the app logo to
/// the app name before smoothly fading into the main application.
class IntroRevealOverlay extends StatefulWidget {
  /// Creates an [IntroRevealOverlay].
  const IntroRevealOverlay({super.key, required this.onFinished});

  /// Invoked once when the intro reveal animation finishes.
  final VoidCallback onFinished;

  @override
  State<IntroRevealOverlay> createState() => _IntroRevealOverlayState();
}

class _IntroRevealOverlayState extends State<IntroRevealOverlay>
    with SingleTickerProviderStateMixin {
  static const Duration _normalDuration = Duration(milliseconds: 3000);
  static const Duration _reducedMotionDuration = Duration(milliseconds: 900);

  late final AnimationController _controller;
  late final Animation<double> _logoOpacity;
  late final Animation<double> _logoScale;
  late final Animation<double> _haloScale;
  late final Animation<double> _haloOpacity;
  late final Animation<double> _expandWidth;
  late final Animation<double> _titleOpacity;
  late final Animation<double> _titleOffsetX;
  late final Animation<double> _subtitleOpacity;
  late final Animation<double> _exitOpacity;
  late final Animation<double> _exitScale;

  bool _started = false;
  bool _reducedMotion = false;
  bool _notifiedFinish = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _normalDuration);
    _controller.addStatusListener(_handleStatus);

    _logoOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.18, curve: Curves.easeOut),
      ),
    );
    _logoScale = Tween<double>(begin: 0.78, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.20, curve: Curves.easeOutCubic),
      ),
    );
    _haloScale = Tween<double>(begin: 0.72, end: 1.24).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.00, 0.32, curve: Curves.easeOutCubic),
      ),
    );
    _haloOpacity =
        TweenSequence<double>(<TweenSequenceItem<double>>[
          TweenSequenceItem<double>(
            tween: Tween<double>(
              begin: 0,
              end: 0.42,
            ).chain(CurveTween(curve: Curves.easeOut)),
            weight: 45,
          ),
          TweenSequenceItem<double>(
            tween: Tween<double>(
              begin: 0.42,
              end: 0,
            ).chain(CurveTween(curve: Curves.easeIn)),
            weight: 55,
          ),
        ]).animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.00, 0.32),
          ),
        );

    _expandWidth = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.24, 0.54, curve: Curves.easeOutCubic),
      ),
    );
    _titleOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.52, curve: Curves.easeOut),
      ),
    );
    _titleOffsetX = Tween<double>(begin: -10, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.30, 0.54, curve: Curves.easeOutCubic),
      ),
    );
    _subtitleOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.42, 0.62, curve: Curves.easeOut),
      ),
    );

    _exitOpacity = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.86, 1.00, curve: Curves.easeOut),
      ),
    );
    _exitScale = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.86, 1.00, curve: Curves.easeOut),
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      _reducedMotion = disableAnimations;
      _controller.duration = disableAnimations
          ? _reducedMotionDuration
          : _normalDuration;
      _controller.forward();
    }
  }

  void _handleStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_notifiedFinish) {
      _notifiedFinish = true;
      widget.onFinished();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatus);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double maxPillWidth = math.max(
      0,
      MediaQuery.sizeOf(context).width - AppSpacing.screenPadding * 2,
    );

    return Semantics(
      label: l10n.appTitle,
      container: true,
      child: Material(
        type: MaterialType.transparency,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (BuildContext context, Widget? child) {
            final double overlayOpacity = _reducedMotion
                ? 1.0
                : _exitOpacity.value;
            final double overlayScale = _reducedMotion ? 1.0 : _exitScale.value;
            final double logoOpacity = _reducedMotion
                ? 1.0
                : _logoOpacity.value;
            final double logoScale = _reducedMotion ? 1.0 : _logoScale.value;
            final double haloOpacity = _reducedMotion
                ? 0.0
                : _haloOpacity.value;
            final double haloScale = _reducedMotion ? 1.0 : _haloScale.value;
            final double expandWidth = _reducedMotion
                ? 1.0
                : _expandWidth.value;
            final double titleOpacity = _reducedMotion
                ? 1.0
                : _titleOpacity.value;
            final double titleOffsetX = _reducedMotion
                ? 0.0
                : _titleOffsetX.value;
            final double subtitleOpacity = _reducedMotion
                ? 1.0
                : _subtitleOpacity.value;

            return AbsorbPointer(
              absorbing: _controller.value < 0.88,
              child: Opacity(
                opacity: overlayOpacity,
                child: ColoredBox(
                  color: AppColors.charcoal,
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        if (haloOpacity > 0)
                          Opacity(
                            opacity: haloOpacity,
                            child: Transform.scale(
                              scale: haloScale,
                              child: Container(
                                width: 112,
                                height: 112,
                                decoration: const BoxDecoration(
                                  color: AppColors.sand,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          ),
                        RepaintBoundary(
                          child: Transform.scale(
                            scale: overlayScale,
                            child: Opacity(
                              opacity: logoOpacity,
                              child: Transform.scale(
                                scale: logoScale,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    maxWidth: maxPillWidth,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.md,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.charcoal,
                                      borderRadius: BorderRadius.circular(
                                        AppSpacing.radiusCard,
                                      ),
                                      border: Border.all(
                                        color: AppColors.sand.withAlpha(0x47),
                                      ),
                                      boxShadow: <BoxShadow>[
                                        BoxShadow(
                                          color: AppColors.charcoal.withAlpha(
                                            0x66,
                                          ),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: <Widget>[
                                          const AppLogoMark(
                                            size: 60,
                                            showBorder: false,
                                          ),
                                          ClipRect(
                                            child: Align(
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              widthFactor: expandWidth,
                                              child: Padding(
                                                padding:
                                                    const EdgeInsetsDirectional.only(
                                                      start: AppSpacing.md,
                                                      end: AppSpacing.sm,
                                                    ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: <Widget>[
                                                    Opacity(
                                                      opacity: titleOpacity,
                                                      child: Transform.translate(
                                                        offset: Offset(
                                                          titleOffsetX,
                                                          0,
                                                        ),
                                                        child: Text(
                                                          l10n.appTitle,
                                                          maxLines: 1,
                                                          softWrap: false,
                                                          style: AppTextStyles
                                                              .h1
                                                              .copyWith(
                                                                letterSpacing:
                                                                    -0.5,
                                                              ),
                                                        ),
                                                      ),
                                                    ),
                                                    Opacity(
                                                      opacity: subtitleOpacity,
                                                      child: Text(
                                                        l10n.introSubtitle,
                                                        maxLines: 1,
                                                        softWrap: false,
                                                        style: AppTextStyles
                                                            .caption,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
