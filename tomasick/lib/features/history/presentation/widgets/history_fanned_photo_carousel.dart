import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/confidence_tier.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/history_formatters.dart';
import '../../domain/scan_record.dart';

/// Overlapping horizontal fanned photo deck for `SCR-06` History.
///
/// Uses a `Stack` + `GestureDetector` rather than `ListView`/`PageView` so
/// center-front z-ordering fans cleanly on both sides and the filter strip
/// remains the screen's single horizontal `ListView`.
class HistoryFannedPhotoCarousel extends StatefulWidget {
  /// Creates a [HistoryFannedPhotoCarousel].
  const HistoryFannedPhotoCarousel({
    super.key,
    required this.scans,
    required this.l10n,
    required this.onOpenScan,
  });

  /// Filtered scans ordered newest-first.
  final List<ScanRecord> scans;

  /// Localized strings.
  final AppLocalizations l10n;

  /// Opens `SCR-06a` detail view when the active front card is tapped.
  final ValueChanged<ScanRecord> onOpenScan;

  @override
  State<HistoryFannedPhotoCarousel> createState() =>
      _HistoryFannedPhotoCarouselState();
}

class _HistoryFannedPhotoCarouselState extends State<HistoryFannedPhotoCarousel>
    with SingleTickerProviderStateMixin {
  static const double _dragStepPx = 88.0;
  static const double _cardWidth = 84.0;
  static const double _cardHeight = 96.0;

  late final AnimationController _controller;
  int _dragStartPage = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this, value: 0.0);
  }

  @override
  void didUpdateWidget(covariant HistoryFannedPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final double maxPage = math.max(0, widget.scans.length - 1).toDouble();
    if (_controller.value > maxPage) {
      _controller.value = maxPage;
    } else if (_controller.value < 0.0) {
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  int _clampedIndex(double value) {
    if (widget.scans.isEmpty) return 0;
    return value.round().clamp(0, widget.scans.length - 1);
  }

  void _animateToPage(int target) {
    if (widget.scans.isEmpty) return;
    final int clamped = target.clamp(0, widget.scans.length - 1);
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _controller.value = clamped.toDouble();
      return;
    }
    _controller.animateTo(
      clamped.toDouble(),
      duration: AppSpacing.transitionDuration,
      curve: Curves.easeOutCubic,
    );
  }

  void _onDragStart(DragStartDetails details) {
    _controller.stop();
    _dragStartPage = _clampedIndex(_controller.value);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (widget.scans.length <= 1) return;
    final double delta = details.primaryDelta ?? 0.0;
    final double maxPage = (widget.scans.length - 1).toDouble();
    final bool outOfBounds =
        (_controller.value < 0.0 && delta > 0.0) ||
        (_controller.value > maxPage && delta < 0.0);
    final double factor = outOfBounds ? 0.28 : 1.0;
    final double next = (_controller.value - (delta / _dragStepPx) * factor)
        .clamp(-0.35, maxPage + 0.35);
    _controller.value = next;
  }

  void _onDragEnd(DragEndDetails details) {
    if (widget.scans.isEmpty) return;
    final int maxIndex = widget.scans.length - 1;
    final double velocity = details.primaryVelocity ?? 0.0;
    final int rounded = _controller.value.round();
    int target;
    if (velocity < -320.0) {
      target = math.max(_dragStartPage + 1, rounded).clamp(0, maxIndex);
    } else if (velocity > 320.0) {
      target = math.min(_dragStartPage - 1, rounded).clamp(0, maxIndex);
    } else {
      target = rounded.clamp(0, maxIndex);
    }
    _animateToPage(target);
  }

  @override
  Widget build(BuildContext context) {
    final List<ScanRecord> scans = widget.scans;
    if (scans.isEmpty) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = widget.l10n;

    return Container(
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
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xs,
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (BuildContext context, _) {
          final double page = _controller.value.clamp(
            -0.35,
            math.max(0, scans.length - 1).toDouble() + 0.35,
          );
          final int activeIndex = _clampedIndex(page);
          final ScanRecord activeScan = scans[activeIndex];
          final String activeClassName = localizedClassName(
            l10n,
            activeScan.primaryClassId,
          );
          final String activeTimestamp = formatIndonesianDateTime(
            activeScan.createdAt,
          );

          final int start = math.max(0, activeIndex - 2);
          final int end = math.min(scans.length - 1, activeIndex + 2);
          final List<int> paintOrder =
              <int>[for (int i = start; i <= end; i++) i]..sort(
                (int a, int b) => (b - page).abs().compareTo((a - page).abs()),
              );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.historyGalleryTitle,
                      style: AppTextStyles.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryContainer,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                    child: Text(
                      l10n.historyGalleryPosition(
                        activeIndex + 1,
                        scans.length,
                      ),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.onPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                child: SizedBox(
                  height: 108,
                  child: ClipRect(
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        for (final int index in paintOrder)
                          _FannedCardItem(
                            key: ValueKey<String>(
                              'fanned-wrap-${scans[index].id}',
                            ),
                            cardKey: Key('fanned-photo-${scans[index].id}'),
                            scan: scans[index],
                            delta: (index - page).clamp(-2.4, 2.4),
                            isCenter: index == activeIndex,
                            cardWidth: _cardWidth,
                            cardHeight: _cardHeight,
                            semanticLabel: l10n
                                .historyGalleryOpenDetailSemantic(
                                  localizedClassName(
                                    l10n,
                                    scans[index].primaryClassId,
                                  ),
                                ),
                            onTap: () {
                              if (index == activeIndex) {
                                widget.onOpenScan(scans[index]);
                              } else {
                                _animateToPage(index);
                              }
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Row(
                children: <Widget>[
                  Semantics(
                    button: true,
                    enabled: activeIndex > 0,
                    label: l10n.historyGalleryPrevSemantic,
                    child: IconButton(
                      onPressed: activeIndex > 0
                          ? () => _animateToPage(activeIndex - 1)
                          : null,
                      tooltip: l10n.historyGalleryPrevSemantic,
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTouchTarget,
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: activeIndex > 0
                            ? AppColors.ink
                            : AppColors.inkFaint,
                      ),
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: () => widget.onOpenScan(activeScan),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusSmallCard,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xs,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              activeClassName,
                              style: AppTextStyles.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                            Text(
                              activeTimestamp,
                              style: AppTextStyles.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    button: true,
                    enabled: activeIndex < scans.length - 1,
                    label: l10n.historyGalleryNextSemantic,
                    child: IconButton(
                      onPressed: activeIndex < scans.length - 1
                          ? () => _animateToPage(activeIndex + 1)
                          : null,
                      tooltip: l10n.historyGalleryNextSemantic,
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTouchTarget,
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      icon: Icon(
                        Icons.chevron_right_rounded,
                        color: activeIndex < scans.length - 1
                            ? AppColors.ink
                            : AppColors.inkFaint,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FannedCardItem extends StatelessWidget {
  const _FannedCardItem({
    super.key,
    required this.cardKey,
    required this.scan,
    required this.delta,
    required this.isCenter,
    required this.cardWidth,
    required this.cardHeight,
    required this.semanticLabel,
    required this.onTap,
  });

  final Key cardKey;
  final ScanRecord scan;
  final double delta;
  final bool isCenter;
  final double cardWidth;
  final double cardHeight;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final double absDelta = delta.abs();
    final double dx = delta * 46.0;
    final double dy = absDelta * absDelta * 4.0;
    final double angle = delta * 0.11;
    final double scale = (1.0 - absDelta * 0.085).clamp(0.76, 1.0);
    final int percent = (scan.primaryScore * 100).round().clamp(0, 100);

    final _PhotoStatusColors status = _photoStatusFor(scan);

    return Transform.translate(
      offset: Offset(dx, dy),
      child: Transform.rotate(
        angle: angle,
        child: Transform.scale(
          scale: scale,
          child: Semantics(
            button: true,
            label: semanticLabel,
            child: GestureDetector(
              key: cardKey,
              onTap: onTap,
              child: Container(
                width: cardWidth,
                height: cardHeight,
                decoration: BoxDecoration(
                  color: status.bg,
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusSmallCard + AppSpacing.xs,
                  ),
                  border: Border.all(
                    color: AppColors.surface,
                    width: AppSpacing.xs,
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: AppColors.navShadow,
                      blurRadius: 12,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    AppSpacing.radiusSmallCard,
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: <Widget>[
                      Image.file(
                        File(scan.resolvedThumbPath),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          color: status.bg,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.eco_rounded,
                            color: status.fg,
                            size: 32,
                          ),
                        ),
                      ),
                      Positioned(
                        top: AppSpacing.xs + 2,
                        right: AppSpacing.xs + 2,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: status.bg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.surface,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(status.icon, size: 13, color: status.fg),
                        ),
                      ),
                      if (isCenter)
                        Positioned(
                          left: AppSpacing.xs + 2,
                          bottom: AppSpacing.xs + 2,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.bentoDarkSurface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                            ),
                            child: Text(
                              '$percent%',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.bentoDarkOnSurface,
                                fontWeight: FontWeight.w700,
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
    );
  }
}

class _PhotoStatusColors {
  const _PhotoStatusColors({
    required this.bg,
    required this.fg,
    required this.icon,
  });

  final Color bg;
  final Color fg;
  final IconData icon;
}

_PhotoStatusColors _photoStatusFor(ScanRecord scan) {
  if (scan.tier == ConfidenceTier.uncertain) {
    return const _PhotoStatusColors(
      bg: AppColors.amberContainer,
      fg: AppColors.onAmber,
      icon: Icons.help_outline_rounded,
    );
  }
  if (isHealthyClass(scan.primaryClassId)) {
    return const _PhotoStatusColors(
      bg: AppColors.primaryContainer,
      fg: AppColors.onPrimary,
      icon: Icons.check_rounded,
    );
  }
  return const _PhotoStatusColors(
    bg: AppColors.tomatoContainer,
    fg: AppColors.onTomatoContainer,
    icon: Icons.warning_amber_rounded,
  );
}
