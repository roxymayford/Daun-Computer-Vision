import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Wraps a Bento card with opacity-free vertical entry slide and scroll-driven
/// overlapping deck motion.
///
/// Strictly avoids `Opacity`, `FadeTransition`, and `AnimatedOpacity` while
/// keeping cards in the reading zone at identity transform for exact hit-tests.
class OverlappingDeckCard extends StatefulWidget {
  /// Creates an [OverlappingDeckCard].
  const OverlappingDeckCard({
    super.key,
    required this.child,
    this.index = 0,
    this.enableScrollOverlap = true,
    this.enableEntrySlide = true,
  });

  /// Card subtree to animate.
  final Widget child;

  /// Visual index used for subtle entry stagger (clamped to first few items).
  final int index;

  /// Enables scroll-driven vertical tuck and rise transforms.
  final bool enableScrollOverlap;

  /// Enables initial vertical rise-and-settle entrance motion.
  final bool enableEntrySlide;

  @override
  State<OverlappingDeckCard> createState() => _OverlappingDeckCardState();
}

class _OverlappingDeckCardState extends State<OverlappingDeckCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _entryAnim;

  ScrollableState? _scrollableState;
  ScrollPosition? _scrollPosition;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    final double start = (widget.index.clamp(0, 4) * 0.08).clamp(0.0, 0.32);
    _entryAnim = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1.0, curve: Curves.easeOutCubic),
    );
    if (widget.enableEntrySlide) {
      _controller.forward();
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.value = 1.0;
      _scrollableState = null;
      _scrollPosition = null;
      return;
    }
    if (widget.enableEntrySlide &&
        !_controller.isAnimating &&
        _controller.value == 0.0) {
      _controller.forward();
    }
    final ScrollableState? nextScrollable = widget.enableScrollOverlap
        ? Scrollable.maybeOf(context)
        : null;
    _scrollableState = nextScrollable;
    _scrollPosition = nextScrollable?.position;
  }

  @override
  void didUpdateWidget(covariant OverlappingDeckCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enableScrollOverlap) {
      _scrollableState = null;
      _scrollPosition = null;
    } else if (_scrollableState == null &&
        !MediaQuery.disableAnimationsOf(context)) {
      _scrollableState = Scrollable.maybeOf(context);
      _scrollPosition = _scrollableState?.position;
    }
    if (!widget.enableEntrySlide) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _entryAnim.dispose();
    _controller.dispose();
    super.dispose();
  }

  ({double dy, double scale, double rotateX}) _computeTransform() {
    final double t = widget.enableEntrySlide ? _entryAnim.value : 1.0;
    final double entryDy = (1.0 - t) * (18.0 + widget.index.clamp(0, 4) * 4.0);
    final double entryScale = 0.96 + 0.04 * t;

    double scrollDy = 0.0;
    double scrollScale = 1.0;
    double rotateX = 0.0;

    if (widget.enableScrollOverlap &&
        _scrollPosition != null &&
        _scrollableState != null) {
      final RenderObject? cardObject = context.findRenderObject();
      final RenderObject? scrollObject = _scrollableState!.context
          .findRenderObject();
      if (cardObject is RenderBox &&
          scrollObject is RenderBox &&
          cardObject.attached &&
          scrollObject.attached &&
          cardObject.hasSize &&
          scrollObject.hasSize) {
        final double viewportHeight = scrollObject.size.height;
        final double height = cardObject.size.height;
        if (viewportHeight > 0 && height > 0) {
          final double cardGlobalY = cardObject.localToGlobal(Offset.zero).dy;
          final double scrollGlobalY = scrollObject
              .localToGlobal(Offset.zero)
              .dy;
          final double top = cardGlobalY - scrollGlobalY;
          final double bottom = top + height;

          if (top < 48.0 && bottom > 0.0) {
            final double p = ((48.0 - top) / height.clamp(100.0, 320.0)).clamp(
              0.0,
              1.0,
            );
            scrollScale = 1.0 - 0.065 * p;
            scrollDy = 16.0 * p;
            rotateX = -0.03 * p;
          } else if (top > viewportHeight - 88.0 &&
              top < viewportHeight + 60.0) {
            final double e = ((top - (viewportHeight - 88.0)) / 148.0).clamp(
              0.0,
              1.0,
            );
            scrollScale = 1.0 - 0.035 * e;
            scrollDy = 14.0 * e;
          }
        }
      }
    }

    return (
      dy: entryDy + scrollDy,
      scale: entryScale * scrollScale,
      rotateX: rotateX,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable?>[_entryAnim, _scrollPosition]),
      child: widget.child,
      builder: (BuildContext context, Widget? child) {
        final Widget content = child ?? widget.child;
        final ({double dy, double scale, double rotateX}) xform =
            _computeTransform();

        if ((xform.dy - 0.0).abs() < 0.01 &&
            (xform.scale - 1.0).abs() < 0.0005 &&
            (xform.rotateX - 0.0).abs() < 0.0005) {
          return content;
        }

        Widget result = content;
        if (xform.rotateX.abs() >= 0.0005) {
          final Matrix4 perspective = Matrix4.identity()
            ..setEntry(3, 2, 0.0008)
            ..rotateX(xform.rotateX);
          result = Transform(
            alignment: Alignment.center,
            transform: perspective,
            child: result,
          );
        }
        if ((xform.scale - 1.0).abs() >= 0.0005) {
          result = Transform.scale(
            scale: xform.scale,
            alignment: Alignment.center,
            child: result,
          );
        }
        if (xform.dy.abs() >= 0.01) {
          result = Transform.translate(
            offset: Offset(0, xform.dy),
            child: result,
          );
        }

        return RepaintBoundary(child: result);
      },
    );
  }
}

/// Compact circular action indicator used in Bento cards (`32 x 32 dp`).
class BentoActionBadge extends StatelessWidget {
  /// Creates a [BentoActionBadge].
  const BentoActionBadge({
    super.key,
    required this.backgroundColor,
    required this.iconColor,
    this.icon = Icons.north_east_rounded,
    this.size = 32,
  });

  /// Circular badge fill color.
  final Color backgroundColor;

  /// Icon tint color.
  final Color iconColor;

  /// Icon glyph inside the circular badge.
  final IconData icon;

  /// Diameter of the circular badge.
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: backgroundColor, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: Icon(icon, size: math.max(14, size * 0.5), color: iconColor),
    );
  }
}

/// Decorative vertical rounded pill silhouettes inside dark Bento hero cards.
class BentoHeroDecorBars extends StatelessWidget {
  /// Creates a [BentoHeroDecorBars].
  const BentoHeroDecorBars({super.key});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            _DecorBar(height: 54),
            const SizedBox(width: 8),
            _DecorBar(height: 92),
            const SizedBox(width: 8),
            _DecorBar(height: 68),
          ],
        ),
      ),
    );
  }
}

class _DecorBar extends StatelessWidget {
  const _DecorBar({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.bentoDarkDecorBar,
        borderRadius: BorderRadius.circular(10),
      ),
    );
  }
}
