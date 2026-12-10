import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/l10n/app_localizations.dart';
import '../../../app/router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';
import '../data/adaptive_models_providers.dart';
import '../domain/model_descriptor.dart';
import 'adaptive_ui_kit.dart';

/// Screen for switching on-device models, importing `.zip` bundles, or downloading
/// model updates (`Phase 7.4`).
class ModelSwitcherScreen extends ConsumerWidget {
  /// Creates a [ModelSwitcherScreen].
  const ModelSwitcherScreen({super.key});

  void _showSnack(BuildContext context, String msg) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _openPackageDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n, {
    required bool isUrl,
  }) async {
    final TextEditingController ctrl = TextEditingController();
    String? errorMsg;

    final bool? submitted = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setLocalState) {
            return AlertDialog(
              title: Text(
                isUrl
                    ? l10n.modelSwitcherUrlDialogTitle
                    : l10n.modelSwitcherZipDialogTitle,
                style: AppTextStyles.title,
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  TextField(
                    controller: ctrl,
                    style: AppTextStyles.body,
                    decoration: InputDecoration(
                      hintText: isUrl
                          ? l10n.modelSwitcherUrlHint
                          : l10n.modelSwitcherZipPathHint,
                      hintStyle: AppTextStyles.caption.copyWith(
                        color: AppColors.sand.withAlpha(0x73),
                      ),
                    ),
                  ),
                  if (errorMsg != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      errorMsg!,
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.hotPink,
                      ),
                    ),
                  ],
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(false),
                  child: Text(l10n.adaptiveCommonCancel),
                ),
                FilledButton(
                  onPressed: () {
                    final String value = ctrl.text.trim();
                    if (value.isEmpty) {
                      setLocalState(
                        () => errorMsg = l10n.modelSwitcherPathEmptyError,
                      );
                      return;
                    }
                    Navigator.of(ctx).pop(true);
                  },
                  child: Text(l10n.modelSwitcherLoadSubmit),
                ),
              ],
            );
          },
        );
      },
    );

    final String input = ctrl.text.trim();
    ctrl.dispose();
    if (submitted != true || input.isEmpty || !context.mounted) return;

    final AdaptiveModelController notifier = ref.read(
      adaptiveModelControllerProvider.notifier,
    );
    String? err;
    if (isUrl) {
      err = await notifier.downloadFromUrl(Uri.parse(input));
    } else {
      final File file = File(input);
      if (!await file.exists()) {
        err = l10n.modelSwitcherFileNotFoundError;
      } else {
        final Uint8List bytes = await file.readAsBytes();
        err = await notifier.importModelZip(bytes);
      }
    }

    if (!context.mounted) return;
    _showSnack(context, err ?? l10n.modelSwitcherSuccessSnack);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<AdaptiveModelViewState> modelAsync = ref.watch(
      adaptiveModelControllerProvider,
    );

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      appBar: AppBar(
        backgroundColor: AppColors.charcoal,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.sand),
          tooltip: l10n.modelSwitcherBackSemantic,
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
        ),
        title: Text(l10n.modelSwitcherTitle, style: AppTextStyles.h2),
      ),
      body: modelAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.hotPink),
        ),
        error: (Object error, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AdaptiveBannerCard(
            icon: Icons.error_outline_rounded,
            message: error.toString(),
          ),
        ),
        data: (AdaptiveModelViewState viewState) {
          final ModelDescriptor active = viewState.activeModel;
          final List<ModelDescriptor> models = viewState.catalog.models;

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
                      if (viewState.switchingToModelId != null) ...<Widget>[
                        AdaptiveBannerCard(
                          icon: Icons.sync_rounded,
                          message: l10n.modelSwitcherSwitchingBanner(
                            viewState.switchingToModelId!,
                          ),
                          showProgress: true,
                        ),
                        const SizedBox(height: AppSpacing.cardGap),
                      ],
                      if (!active.supportsCustomClasses) ...<Widget>[
                        AdaptiveBannerCard(
                          icon: Icons.info_outline_rounded,
                          message: l10n.modelSwitcherYoloNotice,
                        ),
                        const SizedBox(height: AppSpacing.cardGap),
                      ],
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('model-import-zip-button'),
                              onPressed: () => _openPackageDialog(
                                context,
                                ref,
                                l10n,
                                isUrl: false,
                              ),
                              icon: const Icon(
                                Icons.folder_zip_outlined,
                                size: 18,
                              ),
                              label: Text(l10n.modelSwitcherImportZipButton),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              key: const Key('model-download-url-button'),
                              onPressed: () => _openPackageDialog(
                                context,
                                ref,
                                l10n,
                                isUrl: true,
                              ),
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 18,
                              ),
                              label: Text(l10n.modelSwitcherDownloadUrlButton),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      FilledButton.icon(
                        key: const Key('model-open-bank-button'),
                        onPressed: () => context.push(AppRoutes.prototypeBank),
                        icon: const Icon(Icons.layers_outlined, size: 18),
                        label: Text(l10n.modelSwitcherOpenBankButton),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  0,
                  AppSpacing.screenPadding,
                  MediaQuery.paddingOf(context).bottom + AppSpacing.xxxl,
                ),
                sliver: SliverList.builder(
                  itemCount: models.length,
                  itemBuilder: (BuildContext ctx, int idx) {
                    final ModelDescriptor model = models[idx];
                    final bool isActive = model.modelId == active.modelId;
                    return Padding(
                      key: ValueKey<String>(model.modelId),
                      padding: const EdgeInsets.only(
                        bottom: AppSpacing.cardGap,
                      ),
                      child: AdaptiveSurfaceCard(
                        highlighted: isActive,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(model.name, style: AppTextStyles.title),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'v${model.version} · ${model.runtime.toUpperCase()} · ${model.inputSize}px · ${model.baseClasses.length} kelas dasar',
                              style: AppTextStyles.caption,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Wrap(
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.xs,
                              children: <Widget>[
                                if (isActive)
                                  AdaptiveStatusBadge(
                                    label: l10n.modelSwitcherActiveBadge,
                                    backgroundColor: AppColors.hotPink,
                                    foregroundColor: AppColors.charcoal,
                                    icon: Icons.check_circle_outline_rounded,
                                  ),
                                AdaptiveStatusBadge(
                                  label: model.installed
                                      ? l10n.modelSwitcherInstalledBadge
                                      : l10n.modelSwitcherNotInstalledBadge,
                                  backgroundColor: model.installed
                                      ? AppColors.sand
                                      : AppColors.sand.withAlpha(0x2E),
                                  foregroundColor: model.installed
                                      ? AppColors.charcoal
                                      : AppColors.sand,
                                ),
                                if (model.supportsCustomClasses)
                                  AdaptiveStatusBadge(
                                    label:
                                        l10n.modelSwitcherSupportsCustomBadge,
                                    backgroundColor: AppColors.sand.withAlpha(
                                      0x2E,
                                    ),
                                    foregroundColor: AppColors.sand,
                                    icon: Icons.add_photo_alternate_outlined,
                                  ),
                              ],
                            ),
                            if (!isActive && model.installed) ...<Widget>[
                              const SizedBox(height: AppSpacing.md),
                              OutlinedButton(
                                key: Key('switch-to-${model.modelId}'),
                                onPressed: viewState.switchingToModelId != null
                                    ? null
                                    : () async {
                                        final String? err = await ref
                                            .read(
                                              adaptiveModelControllerProvider
                                                  .notifier,
                                            )
                                            .switchModel(model.modelId);
                                        if (err != null && ctx.mounted) {
                                          _showSnack(ctx, err);
                                        }
                                      },
                                child: Text(l10n.modelSwitcherUseButton),
                              ),
                            ],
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
