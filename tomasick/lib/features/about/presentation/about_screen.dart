import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_config_provider.dart';
import '../../../../core/config/app_version.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_logo_mark.dart';
import '../../adaptive_models/data/adaptive_models_providers.dart';
import '../../adaptive_models/domain/model_descriptor.dart';
import 'widgets/about_eda_hyperparams_section.dart';

/// `SCR-11`: App version, creator details, model version, disclaimer, and dataset screen (`FR-24`, `TC-28`).
class AboutScreen extends ConsumerWidget {
  /// Creates an [AboutScreen].
  const AboutScreen({super.key, this.showBack = true});

  /// Whether to render a back button in the app bar (false when inside shell tab).
  final bool showBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<AppConfig> configAsync = ref.watch(appConfigProvider);
    final ModelDescriptor? activeModel = ref
        .watch(adaptiveModelControllerProvider)
        .asData
        ?.value
        .activeModel;
    final String modelVersion = configAsync.when(
      data: (AppConfig config) => config.modelVersion,
      loading: () => '...',
      error: (_, _) => '-',
    );
    final double bottomPad = showBack
        ? MediaQuery.paddingOf(context).bottom + AppSpacing.xxxl
        : MediaQuery.paddingOf(context).bottom +
              AppSpacing.navHeight +
              AppSpacing.navFabRaise +
              AppSpacing.xxxl;

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      appBar: AppBar(
        backgroundColor: AppColors.charcoal,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        leading: showBack
            ? IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.sand,
                ),
                tooltip: l10n.aboutBackSemantic,
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
              )
            : null,
        title: Text(l10n.aboutTitle, style: AppTextStyles.h2),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.sm,
          AppSpacing.screenPadding,
          bottomPad,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const AppLogoMark(size: 56),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(l10n.appTitle, style: AppTextStyles.h1),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              l10n.aboutTagline,
                              style: AppTextStyles.body.copyWith(
                                color: AppColors.sand.withAlpha(0xB8),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Divider(height: 1, color: AppColors.sand.withAlpha(0x38)),
                  const SizedBox(height: AppSpacing.lg),
                  _InfoRow(
                    label: l10n.aboutAppVersionLabel,
                    value: appVersionName,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _InfoRow(
                    label: l10n.aboutModelVersionLabel,
                    value: modelVersion,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _InfoRow(
                    label: l10n.aboutOfflineModeLabel,
                    value: l10n.aboutOfflineModeValue,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _InfoRow(
                    label: l10n.aboutWeatherPrivacyLabel,
                    value: l10n.aboutWeatherPrivacyValue,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.cardGap),
            _SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    l10n.aboutCreatorSectionTitle,
                    style: AppTextStyles.title,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      _CreatorAvatar(
                        semanticLabel: l10n.aboutCreatorPhotoSemantic,
                        onTap: () => showAboutImagePreviewDialog(
                          context: context,
                          assetPath: 'assets/images/creator_photo_full.jpg',
                          title: l10n.aboutCreatorNameValue,
                          closeTooltip: l10n.aboutClosePreviewSemantic,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            _InfoRow(
                              label: l10n.aboutCreatorNameLabel,
                              value: l10n.aboutCreatorNameValue,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _InfoRow(
                              label: l10n.aboutCreatorNimLabel,
                              value: l10n.aboutCreatorNimValue,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            _InfoRow(
                              label: l10n.aboutCreatorClassLabel,
                              value: l10n.aboutCreatorClassValue,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.cardGap),
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.sand.withAlpha(0x2E),
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
                border: Border.all(color: AppColors.sand.withAlpha(0x38)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.sand,
                    size: 22,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          l10n.aboutDisclaimerTitle,
                          style: AppTextStyles.title.copyWith(
                            color: AppColors.sand,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.aboutDisclaimerBody,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.sand,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.cardGap),
            _SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.aboutModelSectionTitle, style: AppTextStyles.title),
                  const SizedBox(height: AppSpacing.md),
                  _BulletLine(text: l10n.aboutModelArchitecture),
                  const SizedBox(height: AppSpacing.sm),
                  _BulletLine(text: l10n.aboutDatasetRoboflow),
                  const SizedBox(height: AppSpacing.sm),
                  _BulletLine(text: l10n.aboutDatasetMerged),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.cardGap),
            _AdaptiveModelsEntryCard(
              title: l10n.aboutAdaptiveModelsTitle,
              subtitle: activeModel != null
                  ? l10n.aboutActiveModelLabel(
                      activeModel.name,
                      activeModel.version,
                    )
                  : l10n.aboutAdaptiveModelsSubtitle,
              actionLabel: l10n.modelSwitcherTitle,
              onTap: () => context.push(AppRoutes.models),
            ),
            const SizedBox(height: AppSpacing.cardGap),
            const AboutEdaHyperparamsSection(),
          ],
        ),
      ),
    );
  }
}

class _CreatorAvatar extends StatelessWidget {
  const _CreatorAvatar({required this.semanticLabel, required this.onTap});

  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final BorderRadius outerRadius = BorderRadius.circular(
      AppSpacing.radiusSmallCard,
    );
    final BorderRadius innerRadius = BorderRadius.circular(
      AppSpacing.radiusSmallCard - 2,
    );

    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: AppColors.sand.withAlpha(0x1F),
        shape: RoundedRectangleBorder(borderRadius: outerRadius),
        child: InkWell(
          key: const Key('about-creator-avatar'),
          onTap: onTap,
          borderRadius: outerRadius,
          child: Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              borderRadius: outerRadius,
              border: Border.all(
                color: AppColors.sand.withAlpha(0x38),
                width: 2,
              ),
            ),
            child: ClipRRect(
              borderRadius: innerRadius,
              child: Image.asset(
                'assets/images/creator_avatar.jpg',
                width: 72,
                height: 72,
                fit: BoxFit.cover,
                semanticLabel: semanticLabel,
                errorBuilder: (_, _, _) => Center(
                  child: Icon(
                    Icons.person_outline_rounded,
                    size: 32,
                    color: AppColors.sand.withAlpha(0xB8),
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

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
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
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(label, style: AppTextStyles.caption),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.hotPink,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(text, style: AppTextStyles.body)),
      ],
    );
  }
}

class _AdaptiveModelsEntryCard extends StatelessWidget {
  const _AdaptiveModelsEntryCard({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.xs),
          Text(
            subtitle,
            style: AppTextStyles.body.copyWith(
              color: AppColors.sand.withAlpha(0xB8),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            key: const Key('about-adaptive-models-button'),
            onPressed: onTap,
            icon: const Icon(Icons.tune_rounded, size: 18),
            label: Text(actionLabel),
          ),
        ],
      ),
    );
  }
}
