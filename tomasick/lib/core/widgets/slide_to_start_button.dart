import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Pill CTA button supporting slide-to-start and direct tap fallback (`DESIGN.md` §4, §7).
class SlideToStartButton extends StatefulWidget {
  /// Creates a [SlideToStartButton].
  const SlideToStartButton({
    super.key,
    required this.label,
    required this.semanticLabel,
    required this.onComplete,
    this.enabled = true,
  });

  /// Visible CTA label centered inside the track.
  final String label;

  /// Accessible TalkBack description explaining slide/tap activation.
  final String semanticLabel;

  /// Invoked when dragged past 70% of the track or tapped directly.
  final VoidCallback onComplete;

  /// Whether user interaction is active.
  final bool enabled;

  @override
  State<SlideToStartButton> createState() => _SlideToStartButtonState();
}

class _SlideToStartButtonState extends State<SlideToStartButton> {
  double _dragOffset = 0;
  bool _isDragging = false;
  bool _completed = false;

  void _triggerComplete() {
    if (!widget.enabled || _completed) return;
    _completed = true;
    widget.onComplete();
  }

  @override
  void didUpdateWidget(covariant SlideToStartButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled && !oldWidget.enabled) {
      _completed = false;
      _dragOffset = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    const double height = AppSpacing.primaryButtonHeight;
    const double handleSize = AppSpacing.minTouchTarget;
    const double inset = (height - handleSize) / 2;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      onTap: widget.enabled ? _triggerComplete : null,
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 280;
          final double maxTravel = math.max(
            0.0,
            width - handleSize - inset * 2,
          );
          final double progress = maxTravel > 0
              ? (_dragOffset / maxTravel).clamp(0.0, 1.0)
              : 0.0;
          final double labelOpacity = (1.0 - (progress * 1.4)).clamp(0.0, 1.0);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.enabled ? _triggerComplete : null,
            onHorizontalDragStart: widget.enabled
                ? (_) {
                    setState(() {
                      _isDragging = true;
                    });
                  }
                : null,
            onHorizontalDragUpdate: widget.enabled
                ? (DragUpdateDetails details) {
                    setState(() {
                      _dragOffset = (_dragOffset + details.delta.dx).clamp(
                        0.0,
                        maxTravel,
                      );
                    });
                  }
                : null,
            onHorizontalDragEnd: widget.enabled
                ? (_) {
                    final bool thresholdMet =
                        maxTravel > 0 && _dragOffset >= maxTravel * 0.7;
                    if (thresholdMet) {
                      setState(() {
                        _isDragging = false;
                        _dragOffset = maxTravel;
                      });
                      _triggerComplete();
                    } else {
                      setState(() {
                        _isDragging = false;
                        _dragOffset = 0;
                      });
                    }
                  }
                : null,
            onHorizontalDragCancel: () {
              if (_completed) return;
              setState(() {
                _isDragging = false;
                _dragOffset = 0;
              });
            },
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: AppColors.charcoal,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(color: AppColors.sand.withAlpha(0x47)),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.charcoal.withAlpha(0x99),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Positioned(
                    right: AppSpacing.lg,
                    child: Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: widget.enabled
                          ? AppColors.sand.withAlpha(0xB8)
                          : AppColors.sand.withAlpha(0x73),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: handleSize + AppSpacing.md,
                    ),
                    child: Opacity(
                      opacity: labelOpacity,
                      child: Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.title.copyWith(
                          color: widget.enabled
                              ? AppColors.sand
                              : AppColors.sand.withAlpha(0x73),
                        ),
                      ),
                    ),
                  ),
                  AnimatedPositioned(
                    duration: _isDragging || disableAnimations
                        ? Duration.zero
                        : const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    left: inset + _dragOffset,
                    top: inset,
                    child: Container(
                      width: handleSize,
                      height: handleSize,
                      decoration: BoxDecoration(
                        color: widget.enabled
                            ? AppColors.hotPink
                            : AppColors.sand.withAlpha(0x1F),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.keyboard_double_arrow_right_rounded,
                        size: 24,
                        color: widget.enabled
                            ? AppColors.charcoal
                            : AppColors.sand.withAlpha(0x73),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
