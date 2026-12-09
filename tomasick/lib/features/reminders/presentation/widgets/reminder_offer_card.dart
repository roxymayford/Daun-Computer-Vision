import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/reminder_entry.dart';
import '../../domain/reminder_permission_status.dart';
import '../../domain/reminder_repository.dart';
import '../../domain/reminder_scheduler.dart';
import '../reminder_providers.dart';

/// Compact follow-up reminder card shown on `SCR-04` for diseased leaves
/// (`FR-30`, `NFR-02`, `TC-37`).
class ReminderOfferCard extends ConsumerStatefulWidget {
  /// Creates a [ReminderOfferCard].
  const ReminderOfferCard({
    super.key,
    required this.scanId,
    required this.classId,
  });

  /// Persisted scan ID.
  final int scanId;

  /// Canonical detected disease class ID.
  final String classId;

  @override
  ConsumerState<ReminderOfferCard> createState() => _ReminderOfferCardState();
}

class _ReminderOfferCardState extends ConsumerState<ReminderOfferCard> {
  static const List<int> _dayChoices = <int>[1, 3, 7];

  int _selectedDays = 3;
  bool _busy = false;
  bool _active = false;
  int? _confirmedDays;
  bool _permissionDenied = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    final Result<List<ReminderEntry>, Failure> res = await ref
        .read(reminderRepositoryProvider)
        .getForScan(widget.scanId);
    if (!mounted) return;
    res.when(
      success: (List<ReminderEntry> entries) {
        final DateTime nowUtc = DateTime.now().toUtc();
        final bool hasPending = entries.any(
          (ReminderEntry e) => !e.done && e.fireAt.isAfter(nowUtc),
        );
        if (hasPending) {
          setState(() => _active = true);
        }
      },
      failure: (_) {},
    );
  }

  Future<void> _schedule(AppLocalizations l10n) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorText = null;
      _permissionDenied = false;
    });

    final ReminderScheduler scheduler = ref.read(reminderSchedulerProvider);
    final ReminderRepository repo = ref.read(reminderRepositoryProvider);
    final ReminderPermissionStatus permission = await scheduler
        .requestPermission();
    if (!mounted) return;

    if (permission != ReminderPermissionStatus.granted) {
      setState(() {
        _busy = false;
        _permissionDenied = true;
      });
      return;
    }

    final String diseaseName = localizedClassName(l10n, widget.classId);
    final Result<ReminderEntry, Failure> res = await repo.scheduleReminder(
      scanId: widget.scanId,
      delay: Duration(days: _selectedDays),
      title: l10n.reminderNotificationTitle,
      body: l10n.reminderNotificationBody(diseaseName),
    );
    if (!mounted) return;

    res.when(
      success: (_) {
        setState(() {
          _busy = false;
          _active = true;
          _confirmedDays = _selectedDays;
        });
      },
      failure: (_) {
        setState(() {
          _busy = false;
          _errorText = l10n.reminderScheduleError;
        });
      },
    );
  }

  Future<void> _cancel() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorText = null;
    });

    final Result<void, Failure> res = await ref
        .read(reminderRepositoryProvider)
        .cancelForScan(widget.scanId);
    if (!mounted) return;

    res.when(
      success: (_) {
        setState(() {
          _busy = false;
          _active = false;
          _confirmedDays = null;
        });
      },
      failure: (_) {
        setState(() => _busy = false);
      },
    );
  }

  Future<void> _openSettings() async {
    await ref.read(reminderSchedulerProvider).openSettings();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.sand.withAlpha(0x1F),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      ),
      child: _active ? _buildActive(l10n) : _buildSetup(l10n),
    );
  }

  Widget _buildActive(AppLocalizations l10n) {
    final String heading = _confirmedDays != null
        ? l10n.reminderScheduledTitle(_confirmedDays!)
        : l10n.reminderActiveTitle;

    return Row(
      children: <Widget>[
        const Icon(
          Icons.notifications_active_outlined,
          size: 20,
          color: AppColors.hotPink,
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            heading,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        TextButton(
          onPressed: _busy ? null : _cancel,
          child: Text(l10n.reminderCancelButton),
        ),
      ],
    );
  }

  Widget _buildSetup(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Row(
          children: <Widget>[
            Icon(
              Icons.notifications_none_rounded,
              size: 18,
              color: AppColors.sand.withAlpha(0xB8),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                l10n.reminderCardTitle,
                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            for (final int days in _dayChoices)
              ChoiceChip(
                label: Text(l10n.reminderDayOption(days)),
                selected: _selectedDays == days,
                onSelected: _busy
                    ? null
                    : (_) => setState(() {
                        _selectedDays = days;
                        _errorText = null;
                      }),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: <Widget>[
            Expanded(
              child: FilledButton.tonal(
                onPressed: _busy ? null : () => _schedule(l10n),
                child: Text(l10n.reminderScheduleButton),
              ),
            ),
          ],
        ),
        if (_permissionDenied) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: <Widget>[
              Text(
                l10n.reminderPermissionDisabled,
                style: AppTextStyles.caption,
              ),
              const SizedBox(width: AppSpacing.xs),
              TextButton(
                onPressed: _openSettings,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 2,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(l10n.reminderOpenSettings),
              ),
            ],
          ),
        ],
        if (_errorText != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            _errorText!,
            style: AppTextStyles.caption.copyWith(color: AppColors.hotPink),
          ),
        ],
      ],
    );
  }
}
