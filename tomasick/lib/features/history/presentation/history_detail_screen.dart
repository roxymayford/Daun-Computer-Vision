import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_config_provider.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/confidence_tier.dart';
import '../../../../core/detection/detection.dart';
import '../../../../core/detection/detector_repository.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/detection/scan_summary.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../dashboard/domain/scan_severity.dart';
import '../../dashboard/presentation/dashboard_providers.dart';
import '../../disease_info/domain/disease_info.dart';
import '../../disease_info/presentation/disease_providers.dart';
import '../../feedback/presentation/feedback_sheet.dart';
import '../../locations/presentation/location_picker_sheet.dart';
import '../../locations/presentation/location_providers.dart';
import '../../reminders/presentation/reminder_providers.dart';
import '../../result/data/still_image_normalizer.dart';
import '../../result/domain/still_scan_input.dart';
import '../../result/presentation/widgets/still_detection_image.dart';
import '../data/drift_scan_repository.dart';
import '../domain/history_formatters.dart';
import '../domain/scan_record.dart';
import 'history_providers.dart';
import 'widgets/history_delete_dialogs.dart';

/// `SCR-06a`: Saved scan history detail screen with bounding boxes and delete
/// confirmation (`FR-17`, `FR-18`, `TC-19`, `DESIGN.md` §5).
class HistoryDetailScreen extends ConsumerWidget {
  /// Creates a [HistoryDetailScreen].
  const HistoryDetailScreen({super.key, required this.scanId});

  /// Database ID of the scan to show (`null` when route parameter is invalid).
  final int? scanId;

  void _showSnack(BuildContext context, String message) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openFeedback(
    BuildContext context,
    AppLocalizations l10n,
    int scanId,
  ) async {
    final bool saved = await showFeedbackSheet(context, scanId: scanId);
    if (saved && context.mounted) {
      _showSnack(context, l10n.feedbackSavedSnack);
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ScanRecord scan,
  ) async {
    final String className = localizedClassName(l10n, scan.primaryClassId);
    final bool confirmed = await showDeleteSingleScanDialog(
      context,
      l10n,
      className,
    );
    if (!confirmed || !context.mounted) return;

    final Result<void, Failure> res = await ref
        .read(scanRepositoryProvider)
        .deleteScan(scan.id);
    if (!context.mounted) return;

    res.when(
      success: (_) {
        unawaited(ref.read(reminderRepositoryProvider).cancelForScan(scan.id));
        _showSnack(context, l10n.historyDeletedOneSnack);
        context.pop();
      },
      failure: (_) => _showSnack(context, l10n.historyDeleteFailedSnack),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final int? id = scanId;

    if (id == null) {
      return _buildScaffold(
        context: context,
        l10n: l10n,
        topContent: const _TopBackdropPlaceholder(
          icon: Icons.eco_rounded,
          iconColor: AppColors.inkMuted,
        ),
        sheetContent: _NotFoundSheetBody(
          l10n: l10n,
          title: l10n.historyDetailNotFoundTitle,
          body: l10n.historyDetailNotFoundBody,
          onBack: () => context.pop(),
        ),
      );
    }

    final AsyncValue<ScanDetail?> detailAsync = ref.watch(
      historyDetailProvider(id),
    );

    return detailAsync.when(
      loading: () => _buildScaffold(
        context: context,
        l10n: l10n,
        topContent: const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        sheetContent: _LoadingSheetBody(title: l10n.historyDetailTitle),
      ),
      error: (_, _) => _buildScaffold(
        context: context,
        l10n: l10n,
        topContent: const _TopBackdropPlaceholder(
          icon: Icons.error_outline_rounded,
          iconColor: AppColors.tomato,
        ),
        sheetContent: _NotFoundSheetBody(
          l10n: l10n,
          title: l10n.historyDetailTitle,
          body: l10n.historyLoadError,
          onBack: () => context.pop(),
        ),
      ),
      data: (ScanDetail? detail) {
        if (detail == null) {
          return _buildScaffold(
            context: context,
            l10n: l10n,
            topContent: const _TopBackdropPlaceholder(
              icon: Icons.eco_rounded,
              iconColor: AppColors.inkMuted,
            ),
            sheetContent: _NotFoundSheetBody(
              l10n: l10n,
              title: l10n.historyDetailNotFoundTitle,
              body: l10n.historyDetailNotFoundBody,
              onBack: () => context.pop(),
            ),
          );
        }

        final AsyncValue<AppConfig> configAsync = ref.watch(appConfigProvider);
        final AsyncValue<NormalizedStillImage?> imageAsync = ref.watch(
          historyDetailImageProvider(detail.scan.resolvedImagePath),
        );

        final Widget topImage = _buildTopMedia(
          l10n: l10n,
          detail: detail,
          configAsync: configAsync,
          imageAsync: imageAsync,
        );

        return _buildScaffold(
          context: context,
          l10n: l10n,
          topContent: topImage,
          topTrailingAction: _TopCircleButton(
            icon: Icons.delete_outline_rounded,
            semanticLabel: l10n.historyDeleteOneSemantic,
            onTap: () => _confirmDelete(context, ref, l10n, detail.scan),
          ),
          sheetContent: _DetailSheetBody(
            detail: detail,
            l10n: l10n,
            onOpenDisease: (String classId) =>
                context.push(AppRoutes.diseaseDetail(classId)),
            onFeedback: () => _openFeedback(context, l10n, detail.scan.id),
            onDelete: () => _confirmDelete(context, ref, l10n, detail.scan),
            onMarkHandled: () =>
                _markHandled(context, ref, l10n, detail.scan.id),
            onUnmarkHandled: () =>
                _unmarkHandled(context, ref, l10n, detail.scan.id),
            onPickLocation: () =>
                _pickLocation(context, ref, l10n, detail.scan),
          ),
        );
      },
    );
  }

  Future<void> _markHandled(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    int scanId,
  ) async {
    final Result<void, Failure> res = await ref
        .read(scanRepositoryProvider)
        .markHandled(scanId);
    if (!context.mounted) return;
    res.when(
      success: (_) {
        unawaited(ref.read(reminderRepositoryProvider).cancelForScan(scanId));
        final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
          context,
        );
        messenger
          ?..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(l10n.dashboardMarkedHandledSnack),
              action: SnackBarAction(
                label: l10n.dashboardUndoButton,
                onPressed: () {
                  ref.read(scanRepositoryProvider).unmarkHandled(scanId);
                },
              ),
            ),
          );
      },
      failure: (_) => _showSnack(context, l10n.dashboardHandledActionError),
    );
  }

  Future<void> _unmarkHandled(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    int scanId,
  ) async {
    final Result<void, Failure> res = await ref
        .read(scanRepositoryProvider)
        .unmarkHandled(scanId);
    if (!context.mounted) return;
    res.when(
      success: (_) => _showSnack(context, l10n.historyUnmarkedHandledSnack),
      failure: (_) => _showSnack(context, l10n.dashboardHandledActionError),
    );
  }

  Future<void> _pickLocation(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    ScanRecord scan,
  ) async {
    final LocationSelectionResult? selection = await showLocationPickerSheet(
      context,
      selectedLocationId: scan.locationId,
    );
    if (selection == null || !context.mounted) return;

    final Result<void, Failure> res = await ref
        .read(scanRepositoryProvider)
        .setLocation(scan.id, selection.locationId);
    if (!context.mounted) return;
    res.when(
      success: (_) => _showSnack(context, l10n.locationSavedSnack),
      failure: (_) => _showSnack(context, l10n.locationSaveErrorSnack),
    );
  }

  Widget _buildTopMedia({
    required AppLocalizations l10n,
    required ScanDetail detail,
    required AsyncValue<AppConfig> configAsync,
    required AsyncValue<NormalizedStillImage?> imageAsync,
  }) {
    final AppConfig? config = configAsync.asData?.value;
    if (imageAsync.isLoading || (configAsync.isLoading && config == null)) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    final NormalizedStillImage? image = imageAsync.asData?.value;
    if (image == null || config == null) {
      return _TopBackdropPlaceholder(
        icon: Icons.broken_image_outlined,
        iconColor: AppColors.inkFaint,
        caption: l10n.historyDetailImageMissing,
      );
    }

    final List<Detection> detections = detail.detections
        .map(
          (StoredDetection d) => Detection(
            classId: d.classId,
            score: d.score,
            box: BoxRect(
              left: d.x1 * image.width,
              top: d.y1 * image.height,
              right: d.x2 * image.width,
              bottom: d.y2 * image.height,
            ),
            normalizedBox: d.normalizedBox,
          ),
        )
        .toList(growable: false);

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.minTouchTarget + AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: StillDetectionImage(
          output: StillDetectionOutput(
            imageBytes: image.bytes,
            imageWidth: image.width,
            imageHeight: image.height,
            detections: detections,
            inferenceMs: 0,
          ),
          config: config,
        ),
      ),
    );
  }

  Widget _buildScaffold({
    required BuildContext context,
    required AppLocalizations l10n,
    required Widget topContent,
    required Widget sheetContent,
    Widget? topTrailingAction,
  }) {
    final double maxSheetHeight = MediaQuery.sizeOf(context).height * 0.56;

    return Scaffold(
      backgroundColor: AppColors.cameraBackdrop,
      body: Column(
        children: <Widget>[
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                topContent,
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: <Widget>[
                          _TopCircleButton(
                            icon: Icons.arrow_back_rounded,
                            semanticLabel: l10n.historyDetailBackSemantic,
                            onTap: () => context.pop(),
                          ),
                          const Spacer(),
                          ?topTrailingAction,
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSheetHeight),
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppSpacing.radiusSheetTop),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.md,
                    AppSpacing.screenPadding,
                    AppSpacing.xl,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Center(
                        child: Container(
                          width: AppSpacing.xxxl + AppSpacing.sm,
                          height: AppSpacing.xs,
                          decoration: BoxDecoration(
                            color: AppColors.divider,
                            borderRadius: BorderRadius.circular(
                              AppSpacing.radiusPill,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      sheetContent,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopCircleButton extends StatelessWidget {
  const _TopCircleButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
  });

  final IconData icon;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: AppColors.cameraControlScrim,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: AppSpacing.minTouchTarget,
            height: AppSpacing.minTouchTarget,
            child: Tooltip(
              message: semanticLabel,
              child: Icon(
                icon,
                size: 22,
                color: AppColors.cameraControlForeground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBackdropPlaceholder extends StatelessWidget {
  const _TopBackdropPlaceholder({
    required this.icon,
    required this.iconColor,
    this.caption,
  });

  final IconData icon;
  final Color iconColor;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: AppSpacing.xxxl * 2 + AppSpacing.lg,
              height: AppSpacing.xxxl * 2 + AppSpacing.lg,
              decoration: const BoxDecoration(
                color: AppColors.cameraControlScrim,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: iconColor),
            ),
            if (caption != null) ...<Widget>[
              const SizedBox(height: AppSpacing.md),
              Text(
                caption!,
                textAlign: TextAlign.center,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.cameraControlForeground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadingSheetBody extends StatelessWidget {
  const _LoadingSheetBody({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Row(
        children: <Widget>[
          const SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(child: Text(title, style: AppTextStyles.title)),
        ],
      ),
    );
  }
}

class _NotFoundSheetBody extends StatelessWidget {
  const _NotFoundSheetBody({
    required this.l10n,
    required this.title,
    required this.body,
    required this.onBack,
  });

  final AppLocalizations l10n;
  final String title;
  final String body;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(title, style: AppTextStyles.h2),
        const SizedBox(height: AppSpacing.xs),
        Text(
          body,
          style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(onPressed: onBack, child: Text(l10n.resultBackButton)),
      ],
    );
  }
}

class _DetailSheetBody extends ConsumerWidget {
  const _DetailSheetBody({
    required this.detail,
    required this.l10n,
    required this.onOpenDisease,
    required this.onFeedback,
    required this.onDelete,
    required this.onMarkHandled,
    required this.onUnmarkHandled,
    required this.onPickLocation,
  });

  final ScanDetail detail;
  final AppLocalizations l10n;
  final ValueChanged<String> onOpenDisease;
  final VoidCallback onFeedback;
  final VoidCallback onDelete;
  final VoidCallback onMarkHandled;
  final VoidCallback onUnmarkHandled;
  final VoidCallback onPickLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ScanRecord scan = detail.scan;
    final ScanSummary summary = detail.summary;
    final DiseaseSeverityLookup severityLookup = ref.watch(
      diseaseSeverityLookupProvider,
    );
    final bool isHighSeverity =
        severityOf(scan, severityLookup) == ScanSeverity.high;
    final String? locationName = scan.locationId == null
        ? null
        : ref.watch(locationMapProvider)[scan.locationId]?.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            _MetaChip(
              icon: Icons.schedule_rounded,
              label: formatIndonesianDateTime(scan.createdAt),
              backgroundColor: AppColors.surfaceMuted,
              foregroundColor: AppColors.inkMuted,
            ),
            _MetaChip(
              icon: scan.source == ScanSource.gallery
                  ? Icons.photo_library_outlined
                  : Icons.photo_camera_outlined,
              label: scan.source == ScanSource.gallery
                  ? l10n.historySourceGallery
                  : l10n.historySourceCapture,
              backgroundColor: AppColors.surfaceMuted,
              foregroundColor: AppColors.inkMuted,
            ),
            if (scan.isCorrected)
              _MetaChip(
                icon: Icons.edit_note_rounded,
                label: l10n.historyCorrectedBadge,
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryContainer,
              ),
            if (isHighSeverity && scan.isHandled)
              _MetaChip(
                icon: Icons.check_circle_rounded,
                label: l10n.historyHandledBadge(
                  formatIndonesianShortDate(scan.handledAt!),
                ),
                backgroundColor: AppColors.healthyContainer,
                foregroundColor: AppColors.onHealthyContainer,
              ),
            _ClickableLocationMetaChip(
              label: locationName == null
                  ? l10n.locationChipNone
                  : l10n.locationChipValue(locationName),
              assigned: locationName != null,
              onTap: onPickLocation,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (summary.tier == ConfidenceTier.uncertain)
          _buildUncertain(summary)
        else
          _buildConfident(ref, summary),
        if (isHighSeverity) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          if (scan.isHandled)
            OutlinedButton.icon(
              onPressed: onUnmarkHandled,
              icon: const Icon(Icons.undo_rounded, size: 20),
              label: Text(l10n.historyUnmarkHandledButton),
            )
          else
            FilledButton.tonalIcon(
              onPressed: onMarkHandled,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primaryContainer,
                foregroundColor: AppColors.onPrimaryContainer,
              ),
              icon: const Icon(Icons.check_circle_outline_rounded, size: 20),
              label: Text(l10n.historyMarkHandledButton),
            ),
        ],
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: onFeedback,
          child: Text(
            scan.isCorrected
                ? l10n.resultActionEditWrong
                : l10n.resultActionWrong,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: onDelete,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.tomato,
            side: const BorderSide(color: AppColors.tomato),
          ),
          icon: const Icon(Icons.delete_outline_rounded, size: 20),
          label: Text(l10n.historyDeleteOneButton),
        ),
      ],
    );
  }

  Widget _buildConfident(WidgetRef ref, ScanSummary summary) {
    final String classId = summary.primaryClassId!;
    final double score = summary.primaryScore ?? 0.0;
    final int percent = (score * 100).round().clamp(0, 100);
    final bool healthy = isHealthyClass(classId);

    final Color chipBg = healthy
        ? AppColors.healthyContainer
        : AppColors.tomatoContainer;
    final Color chipFg = healthy
        ? AppColors.onHealthyContainer
        : AppColors.onTomatoContainer;
    final Color barColor = healthy ? AppColors.healthy : AppColors.tomato;
    final IconData statusIcon = healthy
        ? Icons.check_circle_outline_rounded
        : Icons.warning_amber_rounded;
    final String statusLabel = healthy
        ? l10n.resultConfidentHealthy
        : l10n.resultConfidentDisease;

    final AsyncValue<Result<DiseaseInfo, Failure>> diseaseAsync = ref.watch(
      diseaseByIdProvider(classId),
    );
    final String? commonName = diseaseAsync.whenOrNull(
      data: (Result<DiseaseInfo, Failure> res) => res.when(
        success: (DiseaseInfo info) => info.nameCommon,
        failure: (_) => null,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Align(
          alignment: Alignment.centerLeft,
          child: _MetaChip(
            icon: statusIcon,
            label: statusLabel,
            backgroundColor: chipBg,
            foregroundColor: chipFg,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(localizedClassName(l10n, classId), style: AppTextStyles.h1),
        if (healthy) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.resultHealthySubtitle,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
          ),
        ] else if (commonName != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            commonName,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _ConfidenceBar(
          label: l10n.resultConfidenceLabel(percent),
          value: score.clamp(0.0, 1.0),
          color: barColor,
        ),
        if (detail.detections.length > 1) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.resultMultiBoxNote(detail.detections.length),
            style: AppTextStyles.caption,
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: () => onOpenDisease(classId),
          child: Text(
            healthy ? l10n.resultActionCareTips : l10n.resultActionTreat,
          ),
        ),
      ],
    );
  }

  Widget _buildUncertain(ScanSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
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
                Icons.help_outline_rounded,
                color: AppColors.onAmber,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.resultUncertainBanner,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.onAmber,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(l10n.resultUncertainTitle, style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.md),
        for (final CandidateScore candidate in summary.candidates) ...<Widget>[
          _CandidateTile(
            candidate: candidate,
            l10n: l10n,
            onTap: () => onOpenDisease(candidate.classId),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: foregroundColor),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: foregroundColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ConfidenceBar extends StatelessWidget {
  const _ConfidenceBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          label,
          style: AppTextStyles.caption.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: LinearProgressIndicator(
            value: value,
            minHeight: AppSpacing.sm,
            backgroundColor: AppColors.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}

class _CandidateTile extends StatelessWidget {
  const _CandidateTile({
    required this.candidate,
    required this.l10n,
    required this.onTap,
  });

  final CandidateScore candidate;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final int percent = (candidate.score * 100).round().clamp(0, 100);
    final bool healthy = isHealthyClass(candidate.classId);
    final Color badgeBg = healthy
        ? AppColors.healthyContainer
        : AppColors.amberContainer;
    final Color badgeFg = healthy
        ? AppColors.onHealthyContainer
        : AppColors.onAmber;

    return Material(
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    '$percent%',
                    style: AppTextStyles.caption.copyWith(
                      color: badgeFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    localizedClassName(l10n, candidate.classId),
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.inkMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClickableLocationMetaChip extends StatelessWidget {
  const _ClickableLocationMetaChip({
    required this.label,
    required this.assigned,
    required this.onTap,
  });

  final String label;
  final bool assigned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg = assigned
        ? AppColors.primaryContainer
        : AppColors.surfaceMuted;
    final Color fg = assigned ? AppColors.onPrimaryContainer : AppColors.ink;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  assigned
                      ? Icons.place_rounded
                      : Icons.add_location_alt_outlined,
                  size: 15,
                  color: fg,
                ),
                const SizedBox(width: AppSpacing.xs),
                Text(
                  label,
                  style: AppTextStyles.caption.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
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
