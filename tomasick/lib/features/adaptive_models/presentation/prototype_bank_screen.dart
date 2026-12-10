import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/adaptive_models_providers.dart';
import '../domain/prototype_bank.dart';
import '../domain/prototype_entry.dart';
import 'adaptive_ui_kit.dart';
import 'add_custom_class_sheet.dart';

/// Screen for inspecting, renaming, deleting, and sharing versioned custom prototypes.
class PrototypeBankScreen extends ConsumerWidget {
  /// Creates a [PrototypeBankScreen].
  const PrototypeBankScreen({super.key, this.samplePicker});

  /// Optional test override forwarded to [showAddCustomClassSheet].
  final SampleImagePicker? samplePicker;

  void _showSnack(BuildContext context, String msg) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _renameClassDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    PrototypeClassEntry entry,
  ) async {
    final TextEditingController ctrl = TextEditingController(
      text: entry.displayName,
    );
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(
          l10n.prototypeBankRenameDialogTitle,
          style: AppTextStyles.title,
        ),
        content: TextField(
          controller: ctrl,
          style: AppTextStyles.body,
          autofocus: true,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.adaptiveCommonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.adaptiveCommonSave),
          ),
        ],
      ),
    );
    final String nextName = ctrl.text.trim();
    ctrl.dispose();
    if (confirmed != true || nextName.isEmpty) return;

    final String? err = await ref
        .read(prototypeBankControllerProvider.notifier)
        .renameClass(entry.classId, nextName);
    if (err != null && context.mounted) {
      _showSnack(context, err);
    }
  }

  Future<void> _deleteClassDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    PrototypeClassEntry entry,
  ) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(l10n.prototypeBankDeleteTitle, style: AppTextStyles.title),
        content: Text(
          l10n.prototypeBankDeleteBody(entry.displayName),
          style: AppTextStyles.body,
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.adaptiveCommonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.prototypeBankDeleteAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(prototypeBankControllerProvider.notifier)
        .removeClass(entry.classId);
  }

  Future<void> _importJsonDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final TextEditingController ctrl = TextEditingController();
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(
          l10n.prototypeBankImportDialogTitle,
          style: AppTextStyles.title,
        ),
        content: TextField(
          controller: ctrl,
          maxLines: 5,
          style: AppTextStyles.caption,
          decoration: InputDecoration(
            hintText: l10n.prototypeBankImportHint,
            hintStyle: AppTextStyles.caption.copyWith(
              color: AppColors.inkFaint,
            ),
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.adaptiveCommonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.adaptiveCommonSave),
          ),
        ],
      ),
    );
    final String raw = ctrl.text.trim();
    ctrl.dispose();
    if (ok != true || raw.isEmpty) return;
    final String? err = await ref
        .read(prototypeBankControllerProvider.notifier)
        .importJson(raw);
    if (err != null && context.mounted) {
      _showSnack(context, err);
    }
  }

  Future<void> _exportJson(BuildContext context, WidgetRef ref) async {
    final Result<String, Failure> res = await ref
        .read(prototypeBankControllerProvider.notifier)
        .exportJson();
    await res.when(
      success: (String jsonText) async {
        try {
          await SharePlus.instance.share(ShareParams(text: jsonText));
        } catch (_) {
          if (context.mounted) {
            _showSnack(context, jsonText);
          }
        }
      },
      failure: (Failure failure) async {
        if (context.mounted) {
          _showSnack(context, failure.message);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<PrototypeBank> bankAsync = ref.watch(
      prototypeBankControllerProvider,
    );
    final bool supportsCustom =
        ref
            .watch(adaptiveModelControllerProvider)
            .asData
            ?.value
            .activeModel
            .supportsCustomClasses ??
        false;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
          tooltip: l10n.prototypeBankBackSemantic,
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
        ),
        title: Text(l10n.prototypeBankTitle, style: AppTextStyles.h2),
      ),
      body: bankAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (Object err, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AdaptiveBannerCard(
            icon: Icons.error_outline_rounded,
            message: err.toString(),
          ),
        ),
        data: (PrototypeBank bank) {
          final List<PrototypeClassEntry> items = bank.entries.values.toList();

          return CustomScrollView(
            slivers: <Widget>[
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.sm,
                  AppSpacing.screenPadding,
                  AppSpacing.cardGap,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text(
                        l10n.prototypeBankVersionLabel(
                          bank.modelId,
                          bank.modelVersion,
                        ),
                        style: AppTextStyles.caption,
                      ),
                      if (!supportsCustom) ...<Widget>[
                        const SizedBox(height: AppSpacing.sm),
                        AdaptiveBannerCard(
                          icon: Icons.info_outline_rounded,
                          message: l10n.modelSwitcherYoloNotice,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        key: const Key('prototype-add-button'),
                        onPressed: () async {
                          final bool saved = await showAddCustomClassSheet(
                            context,
                            samplePicker: samplePicker,
                          );
                          if (saved && context.mounted) {
                            _showSnack(context, l10n.addClassSavedSnack);
                          }
                        },
                        icon: const Icon(Icons.add_rounded, size: 20),
                        label: Text(l10n.prototypeBankAddButton),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: items.isEmpty
                                  ? null
                                  : () => _exportJson(context, ref),
                              icon: const Icon(Icons.upload_outlined, size: 18),
                              label: Text(l10n.prototypeBankExportButton),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _importJsonDialog(context, ref, l10n),
                              icon: const Icon(
                                Icons.download_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.prototypeBankImportButton),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (items.isEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenPadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: AdaptiveSurfaceCard(
                      key: const Key('prototype-empty-state'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            l10n.prototypeBankEmptyTitle,
                            style: AppTextStyles.title,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            l10n.prototypeBankEmptyBody,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    MediaQuery.paddingOf(context).bottom + AppSpacing.xxxl,
                  ),
                  sliver: SliverList.builder(
                    itemCount: items.length,
                    itemBuilder: (BuildContext ctx, int idx) {
                      final PrototypeClassEntry entry = items[idx];
                      return Padding(
                        key: ValueKey<String>(entry.classId),
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.cardGap,
                        ),
                        child: AdaptiveSurfaceCard(
                          highlighted: entry.needsRecapture,
                          child: Row(
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: <Widget>[
                                    Text(
                                      entry.displayName,
                                      style: AppTextStyles.title,
                                    ),
                                    const SizedBox(height: AppSpacing.xs),
                                    Text(
                                      '${l10n.prototypeBankSampleCount(entry.sampleCount)} · ${entry.modelId}',
                                      style: AppTextStyles.caption,
                                    ),
                                    if (entry.needsRecapture) ...<Widget>[
                                      const SizedBox(height: AppSpacing.sm),
                                      AdaptiveStatusBadge(
                                        label: l10n
                                            .prototypeBankNeedsRecaptureBadge,
                                        backgroundColor:
                                            AppColors.tomatoContainer,
                                        foregroundColor:
                                            AppColors.onTomatoContainer,
                                        icon: Icons.camera_alt_outlined,
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              IconButton(
                                key: Key('rename-${entry.classId}'),
                                onPressed: () =>
                                    _renameClassDialog(ctx, ref, l10n, entry),
                                icon: const Icon(
                                  Icons.edit_outlined,
                                  color: AppColors.ink,
                                ),
                                tooltip: l10n.prototypeBankRenameAction,
                                constraints: const BoxConstraints(
                                  minWidth: AppSpacing.minTouchTarget,
                                  minHeight: AppSpacing.minTouchTarget,
                                ),
                              ),
                              IconButton(
                                key: Key('delete-${entry.classId}'),
                                onPressed: () =>
                                    _deleteClassDialog(ctx, ref, l10n, entry),
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.tomato,
                                ),
                                tooltip: l10n.prototypeBankDeleteAction,
                                constraints: const BoxConstraints(
                                  minWidth: AppSpacing.minTouchTarget,
                                  minHeight: AppSpacing.minTouchTarget,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
