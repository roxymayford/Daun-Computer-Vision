import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/confidence_tier.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/history_calendar_helper.dart';
import '../../domain/history_formatters.dart';
import '../../domain/scan_record.dart';

/// Custom Monday-first month calendar showing overlapping photo stacks on
/// dates that have scans (`SCR-06`, `FR-17`).
class HistoryScanCalendar extends StatefulWidget {
  /// Creates a [HistoryScanCalendar].
  const HistoryScanCalendar({
    super.key,
    required this.allScans,
    required this.l10n,
    required this.onSelectDate,
    this.selectedDate,
    this.now,
  });

  /// All saved scans (independent of active class/location filters).
  final List<ScanRecord> allScans;

  /// Localized strings.
  final AppLocalizations l10n;

  /// Currently selected calendar day filter, if any.
  final DateTime? selectedDate;

  /// Called when the user taps a day cell that has at least one scan.
  final ValueChanged<DateTime> onSelectDate;

  /// Optional clock override for deterministic tests.
  final DateTime? now;

  @override
  State<HistoryScanCalendar> createState() => _HistoryScanCalendarState();
}

class _HistoryScanCalendarState extends State<HistoryScanCalendar> {
  late DateTime _visibleMonth;

  @override
  void initState() {
    super.initState();
    _visibleMonth = initialCalendarMonth(
      widget.allScans,
      widget.now ?? DateTime.now(),
    );
  }

  @override
  void didUpdateWidget(covariant HistoryScanCalendar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.allScans.isEmpty && widget.allScans.isNotEmpty) {
      _visibleMonth = initialCalendarMonth(
        widget.allScans,
        widget.now ?? DateTime.now(),
      );
    }
  }

  void _shiftMonth(int deltaMonths) {
    setState(() {
      _visibleMonth = DateTime(
        _visibleMonth.year,
        _visibleMonth.month + deltaMonths,
        1,
      );
    });
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    final double velocity = details.primaryVelocity ?? 0.0;
    if (velocity < -200.0) {
      _shiftMonth(1);
    } else if (velocity > 200.0) {
      _shiftMonth(-1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = widget.l10n;
    final Map<DateTime, List<ScanRecord>> byDay = groupScansByLocalDay(
      widget.allScans,
    );
    final List<DateTime?> cells = buildMonthGridCells(
      _visibleMonth.year,
      _visibleMonth.month,
    );
    final DateTime today = localDayOf(widget.now ?? DateTime.now());
    final DateTime? selectedDay = widget.selectedDate == null
        ? null
        : localDayOf(widget.selectedDate!);

    final int weekCount = cells.length ~/ DateTime.daysPerWeek;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            IconButton(
              key: const Key('calendar-prev-month'),
              onPressed: () => _shiftMonth(-1),
              tooltip: l10n.historyCalendarPrevMonthSemantic,
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: const Icon(
                Icons.chevron_left_rounded,
                color: AppColors.sand,
              ),
            ),
            Expanded(
              child: Text(
                formatIndonesianMonthYear(
                  _visibleMonth.year,
                  _visibleMonth.month,
                ),
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              key: const Key('calendar-next-month'),
              onPressed: () => _shiftMonth(1),
              tooltip: l10n.historyCalendarNextMonthSemantic,
              constraints: const BoxConstraints(
                minWidth: AppSpacing.minTouchTarget,
                minHeight: AppSpacing.minTouchTarget,
              ),
              icon: const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.sand,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        Row(
          children: <Widget>[
            for (int i = 0; i < DateTime.daysPerWeek; i++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Text(
                    formatIndonesianShortWeekday(DateTime(2024, 1, 1 + i)),
                    style: AppTextStyles.caption,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: _onHorizontalDragEnd,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (int row = 0; row < weekCount; row++)
                Padding(
                  padding: EdgeInsets.only(
                    bottom: row == weekCount - 1 ? 0 : AppSpacing.xs,
                  ),
                  child: Row(
                    children: <Widget>[
                      for (int col = 0; col < DateTime.daysPerWeek; col++)
                        Expanded(
                          child: _buildCell(
                            day: cells[row * DateTime.daysPerWeek + col],
                            byDay: byDay,
                            today: today,
                            selectedDay: selectedDay,
                            l10n: l10n,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCell({
    required DateTime? day,
    required Map<DateTime, List<ScanRecord>> byDay,
    required DateTime today,
    required DateTime? selectedDay,
    required AppLocalizations l10n,
  }) {
    if (day == null) {
      return const SizedBox(height: AppSpacing.minTouchTarget);
    }
    final List<ScanRecord> dayScans = byDay[day] ?? const <ScanRecord>[];
    final bool isToday = day == today;
    final bool isSelected = selectedDay != null && day == selectedDay;

    if (dayScans.isEmpty) {
      return _EmptyDayCell(day: day, isToday: isToday, isSelected: isSelected);
    }

    return _PhotoStackDayCell(
      cellKey: Key('calendar-day-${day.year}-${day.month}-${day.day}'),
      day: day,
      scans: dayScans,
      isToday: isToday,
      isSelected: isSelected,
      semanticLabel: l10n.historyCalendarDaySemantic(
        formatIndonesianFullDayMonth(day),
        dayScans.length,
      ),
      onTap: () => widget.onSelectDate(day),
    );
  }
}

class _EmptyDayCell extends StatelessWidget {
  const _EmptyDayCell({
    required this.day,
    required this.isToday,
    required this.isSelected,
  });

  final DateTime day;
  final bool isToday;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.minTouchTarget,
      child: Center(
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.sand : Colors.transparent,
            shape: BoxShape.circle,
            border: isToday && !isSelected
                ? Border.all(color: AppColors.hotPink, width: 1.5)
                : null,
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '${day.day}',
              style: AppTextStyles.caption.copyWith(
                color: isSelected
                    ? AppColors.charcoal
                    : (isToday
                          ? AppColors.sand
                          : AppColors.sand.withAlpha(0xB8)),
                fontWeight: isSelected || isToday
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PhotoStackDayCell extends StatelessWidget {
  const _PhotoStackDayCell({
    required this.cellKey,
    required this.day,
    required this.scans,
    required this.isToday,
    required this.isSelected,
    required this.semanticLabel,
    required this.onTap,
  });

  final Key cellKey;
  final DateTime day;
  final List<ScanRecord> scans;
  final bool isToday;
  final bool isSelected;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final List<ScanRecord> stackScans = scans.take(3).toList(growable: false);
    final Color frontBorderColor = (isSelected || isToday)
        ? AppColors.hotPink
        : AppColors.sand.withAlpha(0x55);

    return Semantics(
      button: true,
      selected: isSelected,
      label: semanticLabel,
      child: InkWell(
        key: cellKey,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusBox),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: SizedBox(
            height: AppSpacing.minTouchTarget,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: <Widget>[
                for (int i = math.min(2, stackScans.length - 1); i >= 0; i--)
                  _MiniStackedPhoto(
                    scan: stackScans[i],
                    layerIndex: i,
                    borderColor: i == 0
                        ? frontBorderColor
                        : AppColors.sand.withAlpha(0x55),
                    borderWidth: i == 0 && (isSelected || isToday) ? 2.0 : 1.5,
                  ),
                if (scans.length > 1)
                  Positioned(
                    top: 2,
                    right: 2,
                    child: Container(
                      height: 15,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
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
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${scans.length}',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.sand,
                            fontWeight: FontWeight.w700,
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
  }
}

class _MiniStackedPhoto extends StatelessWidget {
  const _MiniStackedPhoto({
    required this.scan,
    required this.layerIndex,
    required this.borderColor,
    required this.borderWidth,
  });

  final ScanRecord scan;
  final int layerIndex;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final Offset offset = switch (layerIndex) {
      0 => Offset.zero,
      1 => const Offset(-3.5, 2.0),
      _ => const Offset(3.5, 2.5),
    };
    final double angle = switch (layerIndex) {
      0 => 0.0,
      1 => -0.16,
      _ => 0.14,
    };
    final Color fallbackBg = _fallbackBackgroundFor(scan);
    final Color fallbackFg = _fallbackForegroundFor(scan);

    return Transform.translate(
      offset: offset,
      child: Transform.rotate(
        angle: angle,
        child: Container(
          width: 26,
          height: 32,
          decoration: BoxDecoration(
            color: fallbackBg,
            borderRadius: BorderRadius.circular(AppSpacing.radiusBox),
            border: Border.all(color: borderColor, width: borderWidth),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusBox - 2),
            child: Image.file(
              File(scan.resolvedThumbPath),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Icon(Icons.eco_rounded, size: 14, color: fallbackFg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Color _fallbackBackgroundFor(ScanRecord scan) {
  if (scan.tier == ConfidenceTier.uncertain) {
    return AppColors.charcoal;
  }
  if (isHealthyClass(scan.primaryClassId)) {
    return AppColors.sand;
  }
  return AppColors.hotPink;
}

Color _fallbackForegroundFor(ScanRecord scan) {
  if (scan.tier == ConfidenceTier.uncertain) {
    return AppColors.sand;
  }
  if (isHealthyClass(scan.primaryClassId)) {
    return AppColors.charcoal;
  }
  return AppColors.charcoal;
}
