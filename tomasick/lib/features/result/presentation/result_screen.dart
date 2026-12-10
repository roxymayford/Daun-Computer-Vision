import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/detection/class_ids.dart';
import '../../../../core/detection/confidence_tier.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/detection/scan_summary.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../adaptive_models/data/adaptive_models_providers.dart';
import '../../adaptive_models/domain/prototype_bank.dart';
import '../../adaptive_models/presentation/adaptive_ui_kit.dart';
import '../../adaptive_models/presentation/add_custom_class_sheet.dart';
import '../../disease_info/domain/disease_info.dart';
import '../../disease_info/presentation/disease_providers.dart';
import '../../feedback/domain/feedback_entry.dart';
import '../../feedback/presentation/feedback_providers.dart';
import '../../feedback/presentation/feedback_sheet.dart';
import '../../history/data/drift_scan_repository.dart';
import '../../locations/domain/location_tag.dart';
import '../../locations/presentation/location_picker_sheet.dart';
import '../../locations/presentation/location_providers.dart';
import '../../reminders/presentation/widgets/reminder_offer_card.dart';
import '../../scan/presentation/widgets/photo_tips_sheet.dart';
import '../domain/result_exit.dart';
import '../domain/still_scan_input.dart';
import 'result_providers.dart';
import 'widgets/still_detection_image.dart';

/// `SCR-04`: Still photo analysis results screen (`FR-07..11`, `TC-08..13`).
class ResultScreen extends ConsumerWidget {
  /// Creates a [ResultScreen] for [input].
  const ResultScreen({super.key, required this.input});

  /// Captured or picked photo payload. When `null`, shows a recoverable error.
  final StillScanInput? input;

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
    int? savedScanId,
  ) async {
    if (savedScanId == null) {
      _showSnack(context, l10n.resultFeedbackRequiresHistory);
      return;
    }
    final bool saved = await showFeedbackSheet(context, scanId: savedScanId);
    if (saved && context.mounted) {
      _showSnack(context, l10n.feedbackSavedSnack);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StillScanInput? scanInput = input;

    if (scanInput == null) {
      return _buildScaffold(
        context: context,
        l10n: l10n,
        topContent: const _TopBackdropPlaceholder(
          icon: Icons.error_outline_rounded,
          iconColor: AppColors.hotPink,
        ),
        sheetContent: _ErrorSheetBody(
          l10n: l10n,
          message: l10n.resultErrorDecode,
          onBack: () => context.pop(ResultExit.done),
        ),
      );
    }

    ref.listen<AsyncValue<Result<ResultAnalysisSuccess, Failure>>>(
      resultAnalysisProvider(scanInput),
      (
        AsyncValue<Result<ResultAnalysisSuccess, Failure>>? previous,
        AsyncValue<Result<ResultAnalysisSuccess, Failure>> next,
      ) {
        final Result<ResultAnalysisSuccess, Failure>? previousValue =
            previous?.asData?.value;
        final Result<ResultAnalysisSuccess, Failure>? nextValue =
            next.asData?.value;
        if (previousValue == null &&
            nextValue is Success<ResultAnalysisSuccess, Failure> &&
            nextValue.value.saveFailure != null) {
          _showSnack(context, l10n.historySaveFailedSnack);
        }
      },
    );

    final AsyncValue<Result<ResultAnalysisSuccess, Failure>> analysisAsync = ref
        .watch(resultAnalysisProvider(scanInput));

    return analysisAsync.when(
      loading: () => _buildScaffold(
        context: context,
        l10n: l10n,
        topContent: const Center(
          child: CircularProgressIndicator(color: AppColors.hotPink),
        ),
        sheetContent: _LoadingSheetBody(l10n: l10n),
      ),
      error: (Object error, StackTrace stackTrace) => _buildScaffold(
        context: context,
        l10n: l10n,
        topContent: const _TopBackdropPlaceholder(
          icon: Icons.error_outline_rounded,
          iconColor: AppColors.hotPink,
        ),
        sheetContent: _ErrorSheetBody(
          l10n: l10n,
          message: l10n.resultErrorModel,
          onBack: () => context.pop(ResultExit.done),
        ),
      ),
      data: (Result<ResultAnalysisSuccess, Failure> result) {
        return result.when(
          failure: (Failure failure) {
            final String message = failure is ImageDecodeFailure
                ? l10n.resultErrorDecode
                : l10n.resultErrorModel;
            return _buildScaffold(
              context: context,
              l10n: l10n,
              topContent: const _TopBackdropPlaceholder(
                icon: Icons.broken_image_outlined,
                iconColor: AppColors.hotPink,
              ),
              sheetContent: _ErrorSheetBody(
                l10n: l10n,
                message: message,
                onBack: () => context.pop(ResultExit.done),
              ),
            );
          },
          success: (ResultAnalysisSuccess data) {
            return _buildScaffold(
              context: context,
              l10n: l10n,
              topContent: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.minTouchTarget + AppSpacing.xl,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  child: StillDetectionImage(
                    output: data.output,
                    config: data.config,
                  ),
                ),
              ),
              sheetContent: _SuccessSheetBody(
                data: data,
                l10n: l10n,
                onOpenDisease: (String classId) =>
                    context.push(AppRoutes.diseaseDetail(classId)),
                onRetake: () => context.pop(ResultExit.retake),
                onShowTips: () => showPhotoTipsSheet(context),
                onFeedback: () =>
                    _openFeedback(context, l10n, data.savedScanId),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildScaffold({
    required BuildContext context,
    required AppLocalizations l10n,
    required Widget topContent,
    required Widget sheetContent,
  }) {
    final double maxSheetHeight = MediaQuery.sizeOf(context).height * 0.56;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? _) {
        if (!didPop && context.canPop()) {
          context.pop(ResultExit.done);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.charcoal,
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
                            _TopBackButton(
                              semanticLabel: l10n.resultBackSemantic,
                              onTap: () => context.pop(ResultExit.done),
                            ),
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
                decoration: BoxDecoration(
                  color: AppColors.charcoal,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppSpacing.radiusSheetTop),
                  ),
                  border: Border.all(color: AppColors.sand.withAlpha(0x47)),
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
                              color: AppColors.sand.withAlpha(0x38),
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
      ),
    );
  }
}

class _TopBackButton extends StatelessWidget {
  const _TopBackButton({required this.semanticLabel, required this.onTap});

  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: AppColors.charcoal.withAlpha(0xB8),
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: AppSpacing.minTouchTarget,
            height: AppSpacing.minTouchTarget,
            child: Tooltip(
              message: semanticLabel,
              child: const Icon(
                Icons.arrow_back_rounded,
                size: 22,
                color: AppColors.sand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TopBackdropPlaceholder extends StatelessWidget {
  const _TopBackdropPlaceholder({required this.icon, required this.iconColor});

  final IconData icon;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: AppSpacing.xxxl * 2 + AppSpacing.lg,
        height: AppSpacing.xxxl * 2 + AppSpacing.lg,
        decoration: BoxDecoration(
          color: AppColors.charcoal.withAlpha(0xB8),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 40, color: iconColor),
      ),
    );
  }
}

class _LoadingSheetBody extends StatelessWidget {
  const _LoadingSheetBody({required this.l10n});

  final AppLocalizations l10n;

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
              color: AppColors.hotPink,
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Text(l10n.resultAnalyzing, style: AppTextStyles.title),
          ),
        ],
      ),
    );
  }
}

class _ErrorSheetBody extends StatelessWidget {
  const _ErrorSheetBody({
    required this.l10n,
    required this.message,
    required this.onBack,
  });

  final AppLocalizations l10n;
  final String message;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.hotPink,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Icon(
                  Icons.error_outline_rounded,
                  color: AppColors.charcoal,
                  size: 22,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.resultErrorTitle,
                        style: AppTextStyles.title.copyWith(
                          color: AppColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        message,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.charcoal,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(onPressed: onBack, child: Text(l10n.resultBackButton)),
        ],
      ),
    );
  }
}

class _SuccessSheetBody extends ConsumerWidget {
  const _SuccessSheetBody({
    required this.data,
    required this.l10n,
    required this.onOpenDisease,
    required this.onRetake,
    required this.onShowTips,
    required this.onFeedback,
  });

  final ResultAnalysisSuccess data;
  final AppLocalizations l10n;
  final ValueChanged<String> onOpenDisease;
  final VoidCallback onRetake;
  final VoidCallback onShowTips;
  final VoidCallback onFeedback;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ScanSummary summary = data.summary;
    final int? savedId = data.savedScanId;
    final FeedbackEntry? existingFeedback = savedId == null
        ? null
        : ref.watch(feedbackForScanProvider(savedId)).asData?.value;
    final bool isCorrected = existingFeedback != null;
    final AdaptiveModelViewState? adaptiveState = ref
        .watch(adaptiveModelControllerProvider)
        .asData
        ?.value;
    final PrototypeBank? protoBank = ref
        .watch(prototypeBankControllerProvider)
        .asData
        ?.value;
    final bool supportsCustom =
        adaptiveState?.activeModel.supportsCustomClasses ?? false;
    final int customCount = protoBank?.entries.length ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        switch (summary.tier) {
          ConfidenceTier.confident => _buildConfident(
            context,
            ref,
            summary,
            savedScanId: savedId,
            isCorrected: isCorrected,
          ),
          ConfidenceTier.uncertain => _buildUncertain(
            context,
            summary,
            savedScanId: savedId,
            isCorrected: isCorrected,
          ),
          ConfidenceTier.notDetected => _buildNotDetected(context),
        },
        if (!supportsCustom && customCount > 0) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          AdaptiveBannerCard(
            icon: Icons.info_outline_rounded,
            message: l10n.resultYoloCustomDisabledNote(customCount),
          ),
        ],
        if (supportsCustom &&
            summary.tier != ConfidenceTier.confident) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          AdaptiveSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(l10n.resultUnknownPromptTitle, style: AppTextStyles.title),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.resultUnknownPromptBody,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.sand.withAlpha(0xB8),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  key: const Key('result-add-custom-class'),
                  onPressed: () => showAddCustomClassSheet(context),
                  icon: const Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 18,
                  ),
                  label: Text(l10n.resultUnknownAddAction),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildConfident(
    BuildContext context,
    WidgetRef ref,
    ScanSummary summary, {
    required int? savedScanId,
    required bool isCorrected,
  }) {
    final String classId = summary.primaryClassId!;
    final double score = summary.primaryScore ?? 0.0;
    final int percent = (score * 100).round().clamp(0, 100);
    final bool healthy = isHealthyClass(classId);

    final Color chipBg = healthy ? AppColors.sand : AppColors.hotPink;
    const Color chipFg = AppColors.charcoal;
    final Color barColor = healthy ? AppColors.sand : AppColors.hotPink;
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
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: <Widget>[
            _StatusPill(
              backgroundColor: chipBg,
              foregroundColor: chipFg,
              icon: statusIcon,
              label: statusLabel,
            ),
            if (isCorrected)
              _StatusPill(
                backgroundColor: AppColors.sand,
                foregroundColor: AppColors.charcoal,
                icon: Icons.edit_note_rounded,
                label: l10n.historyCorrectedBadge,
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(localizedClassName(l10n, classId), style: AppTextStyles.h1),
        if (healthy) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.resultHealthySubtitle,
            style: AppTextStyles.body.copyWith(
              color: AppColors.sand.withAlpha(0xB8),
            ),
          ),
        ] else if (commonName != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            commonName,
            style: AppTextStyles.body.copyWith(
              color: AppColors.sand.withAlpha(0xB8),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _ConfidenceBar(
          label: l10n.resultConfidenceLabel(percent),
          value: score.clamp(0.0, 1.0),
          color: barColor,
        ),
        if (data.output.detections.length > 1) ...<Widget>[
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.resultMultiBoxNote(data.output.detections.length),
            style: AppTextStyles.caption,
          ),
        ],
        if (savedScanId != null) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: _ResultLocationChip(scanId: savedScanId),
          ),
        ],
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: () => onOpenDisease(classId),
          child: Text(
            healthy ? l10n.resultActionCareTips : l10n.resultActionTreat,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: onFeedback,
          child: Text(
            isCorrected ? l10n.resultActionEditWrong : l10n.resultActionWrong,
          ),
        ),
        if (savedScanId != null && !healthy) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          ReminderOfferCard(scanId: savedScanId, classId: classId),
        ],
      ],
    );
  }

  Widget _buildUncertain(
    BuildContext context,
    ScanSummary summary, {
    required int? savedScanId,
    required bool isCorrected,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (isCorrected) ...<Widget>[
          Align(
            alignment: Alignment.centerLeft,
            child: _StatusPill(
              backgroundColor: AppColors.sand,
              foregroundColor: AppColors.charcoal,
              icon: Icons.edit_note_rounded,
              label: l10n.historyCorrectedBadge,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.sand.withAlpha(0x2E),
            borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.help_outline_rounded,
                color: AppColors.sand,
                size: 22,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  l10n.resultUncertainBanner,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.sand,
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
        if (savedScanId != null) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: _ResultLocationChip(scanId: savedScanId),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(onPressed: onRetake, child: Text(l10n.resultActionRetake)),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton(
          onPressed: onFeedback,
          child: Text(
            isCorrected ? l10n.resultActionEditWrong : l10n.resultActionWrong,
          ),
        ),
      ],
    );
  }

  Widget _buildNotDetected(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              decoration: BoxDecoration(
                color: AppColors.sand.withAlpha(0x1F),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.eco_rounded,
                color: AppColors.sand.withAlpha(0xB8),
                size: 24,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.resultNotDetectedTitle, style: AppTextStyles.h2),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.resultNotDetectedBody,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.sand.withAlpha(0xB8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(onPressed: onRetake, child: Text(l10n.resultActionRetake)),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: onShowTips,
          icon: const Icon(Icons.lightbulb_outline_rounded, size: 20),
          label: Text(l10n.resultNotDetectedTipsButton),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.backgroundColor,
    required this.foregroundColor,
    required this.icon,
    required this.label,
  });

  final Color backgroundColor;
  final Color foregroundColor;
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
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: foregroundColor),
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
            color: AppColors.sand,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: LinearProgressIndicator(
            value: value,
            minHeight: AppSpacing.sm,
            backgroundColor: AppColors.sand.withAlpha(0x1F),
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
        ? AppColors.sand
        : AppColors.sand.withAlpha(0x2E);
    final Color badgeFg = healthy ? AppColors.charcoal : AppColors.sand;

    return Material(
      color: AppColors.sand.withAlpha(0x1F),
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
                Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.sand.withAlpha(0xB8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultLocationChip extends ConsumerStatefulWidget {
  const _ResultLocationChip({required this.scanId});

  final int scanId;

  @override
  ConsumerState<_ResultLocationChip> createState() =>
      _ResultLocationChipState();
}

class _ResultLocationChipState extends ConsumerState<_ResultLocationChip> {
  int? _locationId;
  String? _locationName;
  bool _saving = false;

  Future<void> _pickLocation(AppLocalizations l10n) async {
    if (_saving) return;
    final LocationSelectionResult? selection = await showLocationPickerSheet(
      context,
      selectedLocationId: _locationId,
    );
    if (selection == null || !mounted) return;

    setState(() => _saving = true);
    final Result<void, Failure> res = await ref
        .read(scanRepositoryProvider)
        .setLocation(widget.scanId, selection.locationId);
    if (!mounted) return;

    res.when(
      success: (_) {
        setState(() {
          _saving = false;
          _locationId = selection.locationId;
          _locationName = selection.locationName;
        });
      },
      failure: (_) {
        setState(() => _saving = false);
        ScaffoldMessenger.maybeOf(context)
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.locationSaveErrorSnack)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    String? resolvedName = _locationName;
    if (_locationId != null) {
      final Map<int, LocationTag> byId = ref.watch(locationMapProvider);
      if (byId.isNotEmpty) {
        resolvedName = byId[_locationId]?.name;
      }
    }

    final bool hasLocation = _locationId != null && resolvedName != null;
    final String label = hasLocation
        ? l10n.locationChipValue(resolvedName)
        : l10n.locationChipNone;

    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: hasLocation ? AppColors.sand : AppColors.sand.withAlpha(0x1F),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: InkWell(
          onTap: _saving ? null : () => _pickLocation(l10n),
          borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    hasLocation
                        ? Icons.place_rounded
                        : Icons.add_location_alt_outlined,
                    size: 16,
                    color: hasLocation ? AppColors.charcoal : AppColors.sand,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Text(
                    label,
                    style: AppTextStyles.caption.copyWith(
                      color: hasLocation ? AppColors.charcoal : AppColors.sand,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    size: 18,
                    color: hasLocation
                        ? AppColors.charcoal
                        : AppColors.sand.withAlpha(0xB8),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
