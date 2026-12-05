import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_config_provider.dart';
import '../../../../core/config/app_version.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../onboarding/presentation/widgets/tomato_onboarding_art.dart';

/// `SCR-11`: App version, model version, disclaimer, dataset, and license screen (`FR-24`, `TC-28`).
class AboutScreen extends ConsumerWidget {
  /// Creates an [AboutScreen].
  const AboutScreen({super.key, this.showBack = true});

  /// Whether to render a back button in the app bar (false when inside shell tab).
  final bool showBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<AppConfig> configAsync = ref.watch(appConfigProvider);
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
              AppSpacing.xxl;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        leading: showBack
            ? IconButton(
                onPressed: () => context.pop(),
                icon: const Icon(
                  Icons.arrow_back_rounded,
                  color: AppColors.ink,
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
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: TomatoBrandMark(
                            size: 32,
                            color: AppColors.onPrimary,
                          ),
                        ),
                      ),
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
                                color: AppColors.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1, color: AppColors.divider),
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
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.amberContainer,
                borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Icon(
                    Icons.info_outline_rounded,
                    color: AppColors.onAmber,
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
                            color: AppColors.onAmber,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.aboutDisclaimerBody,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.onAmber,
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
            _SurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Text(
                    l10n.aboutLicenseSectionTitle,
                    style: AppTextStyles.title,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  _BulletLine(text: l10n.aboutLicenseUltralytics),
                  const SizedBox(height: AppSpacing.sm),
                  _BulletLine(text: l10n.aboutLicenseFont),
                  const SizedBox(height: AppSpacing.sm),
                  _BulletLine(text: l10n.aboutLicenseOpenMeteo),
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton(
                    onPressed: () {
                      showLicensePage(
                        context: context,
                        applicationName: l10n.appTitle,
                        applicationVersion: appVersionName,
                        applicationIcon: Container(
                          width: AppSpacing.minTouchTarget,
                          height: AppSpacing.minTouchTarget,
                          decoration: const BoxDecoration(
                            color: AppColors.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: const Center(
                            child: TomatoBrandMark(
                              size: 28,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ),
                      );
                    },
                    child: Text(l10n.aboutViewLicensesButton),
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

class _SurfaceCard extends StatelessWidget {
  const _SurfaceCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: AppColors.cardShadow,
            blurRadius: 8,
            offset: Offset(0, 2),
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
              color: AppColors.primary,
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
