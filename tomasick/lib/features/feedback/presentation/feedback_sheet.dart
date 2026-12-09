import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../data/drift_feedback_repository.dart';
import '../domain/feedback_entry.dart';
import '../domain/feedback_labels.dart';
import 'feedback_providers.dart';

/// Opens `SCR-07` feedback correction modal bottom sheet for [scanId] (`FR-19`, `TC-20`).
///
/// Returns `true` when feedback was saved cleanly, `false` otherwise.
Future<bool> showFeedbackSheet(
  BuildContext context, {
  required int scanId,
}) async {
  final bool? saved = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext sheetContext) => FeedbackSheet(scanId: scanId),
  );
  return saved ?? false;
}

/// Returns the localized Indonesian UI label for a `feedback.correct_label` key.
String localizedFeedbackLabel(AppLocalizations l10n, String label) {
  return switch (label) {
    feedbackLabelNotTomato => l10n.feedbackLabelNotTomato,
    feedbackLabelUnknown => l10n.feedbackLabelUnknown,
    _ => localizedClassName(l10n, label),
  };
}

/// `SCR-07`: Modal bottom sheet for correcting a scan prediction (`FR-19`, `DESIGN.md` §5).
class FeedbackSheet extends ConsumerStatefulWidget {
  /// Creates a [FeedbackSheet].
  const FeedbackSheet({super.key, required this.scanId});

  /// Persisted `scans.id` being corrected.
  final int scanId;

  @override
  ConsumerState<FeedbackSheet> createState() => _FeedbackSheetState();
}

class _FeedbackSheetState extends ConsumerState<FeedbackSheet> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _noteController = TextEditingController();

  String? _selectedLabel;
  bool _hydratedFromExisting = false;
  bool _userEditedLabel = false;
  bool _userEditedNote = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _hydrateIfReady(FeedbackEntry? existing) {
    if (_hydratedFromExisting || existing == null) return;
    _hydratedFromExisting = true;
    if (!_userEditedLabel) {
      _selectedLabel = existing.correctLabel;
    }
    if (!_userEditedNote && existing.note != null) {
      _noteController.text = existing.note!;
    }
  }

  Future<void> _submit(AppLocalizations l10n) async {
    if (_isSubmitting) return;
    final String? chosenLabel = _selectedLabel;
    if (chosenLabel == null) {
      setState(() {
        _errorMessage = l10n.feedbackLabelValidationError;
      });
      return;
    }

    final bool formValid = _formKey.currentState?.validate() ?? true;
    if (!formValid) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final Result<FeedbackEntry, Failure> res = await ref
        .read(feedbackRepositoryProvider)
        .saveFeedback(
          SaveFeedbackRequest(
            scanId: widget.scanId,
            correctLabel: chosenLabel,
            note: _noteController.text,
          ),
        );

    if (!mounted) return;
    res.when(
      success: (_) => Navigator.of(context).pop(true),
      failure: (_) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = l10n.feedbackSaveError;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<FeedbackEntry?> existingAsync = ref.watch(
      feedbackForScanProvider(widget.scanId),
    );
    existingAsync.whenData(_hydrateIfReady);

    final double maxHeight = MediaQuery.sizeOf(context).height * 0.88;
    final double bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.charcoal,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(AppSpacing.radiusSheetTop),
            ),
            border: Border.all(color: AppColors.sand.withAlpha(0x47)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Container(
                        width: AppSpacing.xxxl + AppSpacing.sm,
                        height: AppSpacing.xs,
                        decoration: BoxDecoration(
                          color: AppColors.sand.withAlpha(0x38),
                          borderRadius: BorderRadius.circular(
                            AppSpacing.radiusPill,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              l10n.feedbackSheetTitle,
                              style: AppTextStyles.h2,
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: l10n.feedbackCloseSemantic,
                            child: IconButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : () => Navigator.of(context).pop(false),
                              tooltip: l10n.feedbackCloseSemantic,
                              constraints: const BoxConstraints(
                                minWidth: AppSpacing.minTouchTarget,
                                minHeight: AppSpacing.minTouchTarget,
                              ),
                              icon: const Icon(Icons.close_rounded),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenPadding,
                      0,
                      AppSpacing.screenPadding,
                      AppSpacing.lg,
                    ),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            l10n.feedbackSheetSubtitle,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.sand.withAlpha(0xB8),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
                          for (final String label
                              in allFeedbackLabels) ...<Widget>[
                            _FeedbackOptionTile(
                              labelText: localizedFeedbackLabel(l10n, label),
                              selected: _selectedLabel == label,
                              enabled: !_isSubmitting,
                              onTap: () {
                                setState(() {
                                  _userEditedLabel = true;
                                  _selectedLabel = label;
                                  _errorMessage = null;
                                });
                              },
                            ),
                            const SizedBox(height: AppSpacing.sm),
                          ],
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            l10n.feedbackNoteLabel,
                            style: AppTextStyles.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          TextFormField(
                            controller: _noteController,
                            enabled: !_isSubmitting,
                            maxLength: feedbackNoteMaxLength,
                            minLines: 2,
                            maxLines: 4,
                            onChanged: (_) => _userEditedNote = true,
                            style: AppTextStyles.body,
                            decoration: InputDecoration(
                              hintText: l10n.feedbackNoteHint,
                              hintStyle: AppTextStyles.body.copyWith(
                                color: AppColors.sand.withAlpha(0xB8),
                              ),
                              filled: true,
                              fillColor: AppColors.sand.withAlpha(0x1F),
                              contentPadding: const EdgeInsets.all(
                                AppSpacing.lg,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusSmallCard,
                                ),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusSmallCard,
                                ),
                                borderSide: BorderSide.none,
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusSmallCard,
                                ),
                                borderSide: const BorderSide(
                                  color: AppColors.hotPink,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                          if (_errorMessage != null) ...<Widget>[
                            const SizedBox(height: AppSpacing.sm),
                            Semantics(
                              liveRegion: true,
                              child: Container(
                                padding: const EdgeInsets.all(AppSpacing.md),
                                decoration: BoxDecoration(
                                  color: AppColors.hotPink,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusSmallCard,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      size: 20,
                                      color: AppColors.charcoal,
                                    ),
                                    const SizedBox(width: AppSpacing.sm),
                                    Expanded(
                                      child: Text(
                                        _errorMessage!,
                                        style: AppTextStyles.body.copyWith(
                                          color: AppColors.charcoal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: AppSpacing.lg),
                          FilledButton(
                            onPressed: _isSubmitting
                                ? null
                                : () => _submit(l10n),
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.charcoal,
                                    ),
                                  )
                                : Text(l10n.feedbackSubmitButton),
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
    );
  }
}

class _FeedbackOptionTile extends StatelessWidget {
  const _FeedbackOptionTile({
    required this.labelText,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String labelText;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg = selected ? AppColors.sand : AppColors.sand.withAlpha(0x1F);
    final Color fg = selected ? AppColors.charcoal : AppColors.sand;

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: labelText,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
        child: InkWell(
          onTap: enabled ? onTap : null,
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
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 20,
                    color: selected
                        ? AppColors.charcoal
                        : AppColors.sand.withAlpha(0xB8),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      labelText,
                      style: AppTextStyles.body.copyWith(
                        color: fg,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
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
