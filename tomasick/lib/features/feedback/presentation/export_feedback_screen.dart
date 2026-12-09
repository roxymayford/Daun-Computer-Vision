import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../history/domain/history_formatters.dart';
import '../data/export_service.dart';
import '../data/file_sharer.dart';
import '../domain/feedback_entry.dart';
import 'feedback_providers.dart';

/// `SCR-10`: Feedback ZIP export and OS share sheet trigger (`FR-20`, `TC-26`, `DESIGN.md` §5).
class ExportFeedbackScreen extends ConsumerStatefulWidget {
  /// Creates an [ExportFeedbackScreen].
  const ExportFeedbackScreen({super.key});

  @override
  ConsumerState<ExportFeedbackScreen> createState() =>
      _ExportFeedbackScreenState();
}

class _ExportFeedbackScreenState extends ConsumerState<ExportFeedbackScreen> {
  bool _isExporting = false;
  ExportResult? _lastExport;
  String? _errorMessage;

  Future<void> _exportAndShare(AppLocalizations l10n) async {
    if (_isExporting) return;
    setState(() {
      _isExporting = true;
      _errorMessage = null;
    });

    final Result<ExportResult, Failure> exportRes = await ref
        .read(exportServiceProvider)
        .createFeedbackZip();

    if (!mounted) return;
    switch (exportRes) {
      case Err<ExportResult, Failure>(:final failure):
        setState(() {
          _isExporting = false;
          _errorMessage = failure.message;
        });
      case Success<ExportResult, Failure>(:final value):
        setState(() {
          _lastExport = value;
        });
        await _shareExisting(value, l10n);
    }
  }

  Future<void> _shareExisting(
    ExportResult exportResult,
    AppLocalizations l10n,
  ) async {
    final Result<void, Failure> shareRes = await ref
        .read(fileSharerProvider)
        .shareFile(
          filePath: exportResult.zipPath,
          subject: l10n.exportShareSubject,
          text: l10n.exportShareText(exportResult.itemCount),
        );

    if (!mounted) return;
    shareRes.when(
      success: (_) {
        setState(() {
          _isExporting = false;
          _errorMessage = null;
        });
      },
      failure: (_) {
        setState(() {
          _isExporting = false;
          _errorMessage = l10n.exportShareFailed;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<int> countAsync = ref.watch(feedbackCountProvider);
    final double bottomPad =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xxxl;

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      appBar: AppBar(
        backgroundColor: AppColors.charcoal,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.sand),
          tooltip: l10n.exportBackSemantic,
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
        ),
        title: Text(l10n.exportTitle, style: AppTextStyles.h2),
      ),
      body: countAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.hotPink),
        ),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: _ExportErrorCard(
            title: l10n.exportErrorTitle,
            message: l10n.historyLoadError,
          ),
        ),
        data: (int count) {
          final bool hasFeedback = count > 0;
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.md,
              AppSpacing.screenPadding,
              bottomPad,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: AppColors.charcoal,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                    border: Border.all(color: AppColors.sand.withAlpha(0x38)),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.charcoal.withAlpha(0x66),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: hasFeedback
                              ? AppColors.sand
                              : AppColors.sand.withAlpha(0x1F),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          hasFeedback
                              ? Icons.archive_outlined
                              : Icons.inventory_2_outlined,
                          size: 28,
                          color: hasFeedback
                              ? AppColors.charcoal
                              : AppColors.sand.withAlpha(0xB8),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        hasFeedback
                            ? l10n.exportSummaryTitle(count)
                            : l10n.exportEmptyTitle,
                        style: AppTextStyles.h2,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        hasFeedback
                            ? l10n.exportSummaryBody
                            : l10n.exportEmptyBody,
                        style: AppTextStyles.body.copyWith(
                          color: AppColors.sand.withAlpha(0xB8),
                        ),
                      ),
                    ],
                  ),
                ),
                if (_lastExport != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.cardGap),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      color: AppColors.sand,
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusCard,
                      ),
                    ),
                    child: Row(
                      children: <Widget>[
                        const Icon(
                          Icons.check_circle_outline_rounded,
                          color: AppColors.charcoal,
                          size: 24,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                l10n.exportReadyTitle,
                                style: AppTextStyles.title.copyWith(
                                  color: AppColors.charcoal,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                l10n.exportReadyFileInfo(
                                  _lastExport!.fileName,
                                  formatStorageBytes(_lastExport!.zipBytes),
                                ),
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_errorMessage != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.cardGap),
                  _ExportErrorCard(
                    title: l10n.exportErrorTitle,
                    message: _errorMessage!,
                  ),
                ],
                const SizedBox(height: AppSpacing.xl),
                FilledButton.icon(
                  onPressed: (!hasFeedback || _isExporting)
                      ? null
                      : () => _exportAndShare(l10n),
                  icon: _isExporting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: AppColors.charcoal,
                          ),
                        )
                      : const Icon(Icons.ios_share_rounded),
                  label: Text(
                    _isExporting
                        ? l10n.exportCreatingLabel
                        : l10n.exportCreateButton,
                  ),
                ),
                if (_lastExport != null &&
                    hasFeedback &&
                    !_isExporting) ...<Widget>[
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: () => _shareExisting(_lastExport!, l10n),
                    child: Text(l10n.exportShareAgainButton),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ExportErrorCard extends StatelessWidget {
  const _ExportErrorCard({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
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
                    title,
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
    );
  }
}
