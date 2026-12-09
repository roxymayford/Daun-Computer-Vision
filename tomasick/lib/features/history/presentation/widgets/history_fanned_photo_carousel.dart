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
import 'history_scan_calendar.dart';

/// Overlapping horizontal fanned photo deck (with an in-place calendar view
/// toggle) for `SCR-06` History.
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
    this.allScans,
    this.selectedDate,
    this.onSelectDate,
    this.now,
    this.topMargin = 0.0,
    this.initialIndex = 0,
    this.onPageChanged,
  });

  /// Filtered scans ordered newest-first.
  final List<ScanRecord> scans;

  /// All saved scans shown inside the calendar view (defaults to [scans]).
  final List<ScanRecord>? allScans;

  /// Currently selected local calendar day filter, if any.
  final DateTime? selectedDate;

  /// Localized strings.
  final AppLocalizations l10n;

  /// Opens `SCR-06a` detail view when the active front card is tapped.
  final ValueChanged<ScanRecord> onOpenScan;

  /// Called when the user selects a day in calendar mode.
  final ValueChanged<DateTime>? onSelectDate;

  /// Optional clock override passed to [HistoryScanCalendar] in tests.
  final DateTime? now;

  /// Optional top spacing applied only when the card is visible.
  final double topMargin;

  /// Initial active card index restored when the carousel mounts.
  final int initialIndex;

  /// Called whenever the settled active card index changes.
  final ValueChanged<int>? onPageChanged;

  @override
  State<HistoryFannedPhotoCarousel> createState() =>
      _HistoryFannedPhotoCarouselState();
}

class _HistoryFannedPhotoCarouselState extends State<HistoryFannedPhotoCarousel>
    with SingleTickerProviderStateMixin {
  static const double _dragStepPx = 128.0;
  static const double _cardWidth = 160.0;
  static const double _cardHeight = 200.0;

  late final AnimationController _controller;
  int _dragStartPage = 0;
  int _lastReportedIndex = 0;
  bool _showCalendar = false;

  @override
  void initState() {
    super.initState();
    final int initial = widget.scans.isEmpty
        ? 0
        : widget.initialIndex.clamp(0, widget.scans.length - 1);
    _lastReportedIndex = initial;
    _controller = AnimationController.unbounded(
      vsync: this,
      value: initial.toDouble(),
    );
  }

  void _reportPage(int index) {
    if (index == _lastReportedIndex) return;
    _lastReportedIndex = index;
    widget.onPageChanged?.call(index);
  }

  static bool _sameScanIds(List<ScanRecord> a, List<ScanRecord> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  @override
  void didUpdateWidget(covariant HistoryFannedPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameScanIds(oldWidget.scans, widget.scans)) {
      _controller.value = 0.0;
      if (_lastReportedIndex != 0) {
        _lastReportedIndex = 0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.onPageChanged?.call(0);
          }
        });
      }
      return;
    }
    final double maxPage = math.max(0, widget.scans.length - 1).toDouble();
    if (_controller.value > maxPage) {
      _controller.value = maxPage;
      final int clamped = _clampedIndex(maxPage);
      if (clamped != _lastReportedIndex) {
        _lastReportedIndex = clamped;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            widget.onPageChanged?.call(clamped);
          }
        });
      }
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
    _reportPage(clamped);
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
    if (!_showCalendar && scans.isEmpty) {
      return const SizedBox.shrink();
    }

    final AppLocalizations l10n = widget.l10n;
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final Duration animDuration = disableAnimations
        ? Duration.zero
        : AppSpacing.transitionDuration;

    final Widget card = Container(
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: AppColors.sand.withAlpha(0x38)),
      ),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  _showCalendar
                      ? l10n.historyCalendarTitle
                      : l10n.historyGalleryTitle,
                  style: AppTextStyles.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (!_showCalendar && scans.isNotEmpty) ...<Widget>[
                const SizedBox(width: AppSpacing.sm),
                AnimatedBuilder(
                  animation: _controller,
                  builder: (BuildContext context, _) {
                    final int activeIndex = _clampedIndex(
                      _controller.value.clamp(
                        -0.35,
                        math.max(0, scans.length - 1).toDouble() + 0.35,
                      ),
                    );
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.sand,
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
                          color: AppColors.charcoal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    );
                  },
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              _CalendarToggleButton(
                showCalendar: _showCalendar,
                tooltip: _showCalendar
                    ? l10n.historyGalleryToggleSemantic
                    : l10n.historyCalendarToggleSemantic,
                onTap: () => setState(() => _showCalendar = !_showCalendar),
              ),
            ],
          ),
          AnimatedSize(
            duration: animDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: ClipRect(
              child: AnimatedSwitcher(
                duration: animDuration,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder:
                    (Widget? currentChild, List<Widget> previousChildren) {
                      return Stack(
                        alignment: Alignment.topCenter,
                        children: <Widget>[...previousChildren, ?currentChild],
                      );
                    },
                transitionBuilder: (Widget child, Animation<double> animation) {
                  final bool isCalendar =
                      child.key == const ValueKey<String>('calendar');
                  final Offset begin = isCalendar
                      ? const Offset(1.0, 0.0)
                      : const Offset(-1.0, 0.0);
                  return SlideTransition(
                    position: Tween<Offset>(
                      begin: begin,
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  );
                },
                child: _showCalendar
                    ? Padding(
                        key: const ValueKey<String>('calendar'),
                        padding: const EdgeInsets.only(
                          top: AppSpacing.xs,
                          bottom: AppSpacing.sm,
                        ),
                        child: HistoryScanCalendar(
                          allScans: widget.allScans ?? scans,
                          selectedDate: widget.selectedDate,
                          now: widget.now,
                          l10n: l10n,
                          onSelectDate: (DateTime day) {
                            widget.onSelectDate?.call(day);
                            _controller.value = 0.0;
                            _reportPage(0);
                            setState(() => _showCalendar = false);
                          },
                        ),
                      )
                    : _buildGalleryBody(l10n, scans),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.topMargin <= 0.0) {
      return card;
    }
    return Padding(
      padding: EdgeInsets.only(top: widget.topMargin),
      child: card,
    );
  }

  Widget _buildGalleryBody(AppLocalizations l10n, List<ScanRecord> scans) {
    return AnimatedBuilder(
      key: const ValueKey<String>('gallery'),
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
        final List<int> paintOrder = <int>[
          for (int i = start; i <= end; i++) i,
        ]..sort((int a, int b) => (b - page).abs().compareTo((a - page).abs()));

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: AppSpacing.xs),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: _onDragStart,
              onHorizontalDragUpdate: _onDragUpdate,
              onHorizontalDragEnd: _onDragEnd,
              child: SizedBox(
                height: 224,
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
                          semanticLabel: l10n.historyGalleryOpenDetailSemantic(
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
                          ? AppColors.sand
                          : AppColors.sand.withAlpha(0x73),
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
                          ? AppColors.sand
                          : AppColors.sand.withAlpha(0x73),
                    ),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _CalendarToggleButton extends StatelessWidget {
  const _CalendarToggleButton({
    required this.showCalendar,
    required this.tooltip,
    required this.onTap,
  });

  final bool showCalendar;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: showCalendar,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            key: const Key('history-gallery-calendar-toggle'),
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Center(
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: showCalendar
                        ? AppColors.sand
                        : AppColors.sand.withAlpha(0x1F),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    showCalendar
                        ? Icons.photo_library_rounded
                        : Icons.calendar_month_rounded,
                    size: 20,
                    color: showCalendar ? AppColors.charcoal : AppColors.sand,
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
    final double dx = delta * 76.0;
    final double dy = absDelta * absDelta * 6.0;
    final double angle = delta * 0.10;
    final double scale = (1.0 - absDelta * 0.14).clamp(0.72, 1.0);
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
                    color: AppColors.charcoal,
                    width: AppSpacing.xs,
                  ),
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
                        top: AppSpacing.sm,
                        right: AppSpacing.sm,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: status.bg,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.charcoal,
                              width: 2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Icon(status.icon, size: 16, color: status.fg),
                        ),
                      ),
                      if (isCenter)
                        Positioned(
                          left: AppSpacing.sm,
                          bottom: AppSpacing.sm,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.charcoal,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusPill,
                              ),
                              border: Border.all(
                                color: AppColors.sand.withAlpha(0x47),
                              ),
                            ),
                            child: Text(
                              '$percent%',
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.sand,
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
      bg: AppColors.charcoal,
      fg: AppColors.sand,
      icon: Icons.help_outline_rounded,
    );
  }
  if (isHealthyClass(scan.primaryClassId)) {
    return const _PhotoStatusColors(
      bg: AppColors.sand,
      fg: AppColors.charcoal,
      icon: Icons.check_rounded,
    );
  }
  return const _PhotoStatusColors(
    bg: AppColors.hotPink,
    fg: AppColors.charcoal,
    icon: Icons.warning_amber_rounded,
  );
}
