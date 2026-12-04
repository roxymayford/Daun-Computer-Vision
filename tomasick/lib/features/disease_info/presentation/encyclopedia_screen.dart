import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../domain/disease_info.dart';
import 'disease_providers.dart';
import 'widgets/severity_badge.dart';

/// `SCR-09`: Offline tomato disease encyclopedia tab (`FR-21`, `TC-27`).
class EncyclopediaScreen extends ConsumerWidget {
  /// Creates [EncyclopediaScreen].
  const EncyclopediaScreen({super.key});

  void _showAboutPlaceholder(BuildContext context, AppLocalizations l10n) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    if (messenger == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.encyclopediaAboutSoon)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<Result<List<DiseaseInfo>, Failure>> listAsync = ref.watch(
      diseaseListProvider,
    );
    final double bottomClearance =
        MediaQuery.paddingOf(context).bottom +
        AppSpacing.navHeight +
        AppSpacing.navFabRaise +
        AppSpacing.xxl;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: <Widget>[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.xl,
              AppSpacing.screenPadding,
              AppSpacing.lg,
            ),
            sliver: SliverToBoxAdapter(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(l10n.encyclopediaTitle, style: AppTextStyles.h1),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.encyclopediaSubtitle,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  _HeaderCircleButton(
                    icon: Icons.info_outline_rounded,
                    tooltip: l10n.encyclopediaAboutSemantic,
                    onTap: () => _showAboutPlaceholder(context, l10n),
                  ),
                ],
              ),
            ),
          ),
          listAsync.when(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
            ),
            error: (Object error, StackTrace stackTrace) => SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                0,
                AppSpacing.screenPadding,
                bottomClearance,
              ),
              sliver: SliverToBoxAdapter(
                child: _CatalogErrorCard(
                  message: l10n.encyclopediaLoadError,
                  retryLabel: l10n.scanRetryButton,
                  onRetry: () => ref.invalidate(diseaseListProvider),
                ),
              ),
            ),
            data: (Result<List<DiseaseInfo>, Failure> result) {
              return result.when(
                failure: (Failure _) => SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    bottomClearance,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: _CatalogErrorCard(
                      message: l10n.encyclopediaLoadError,
                      retryLabel: l10n.scanRetryButton,
                      onRetry: () => ref.invalidate(diseaseListProvider),
                    ),
                  ),
                ),
                success: (List<DiseaseInfo> diseases) => SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    0,
                    AppSpacing.screenPadding,
                    bottomClearance,
                  ),
                  sliver: SliverList.builder(
                    itemCount: diseases.length,
                    itemBuilder: (BuildContext context, int index) {
                      final DiseaseInfo disease = diseases[index];
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == diseases.length - 1
                              ? 0
                              : AppSpacing.cardGap,
                        ),
                        child: _DiseaseListCard(
                          disease: disease,
                          l10n: l10n,
                          onTap: () => context.push(
                            AppRoutes.diseaseDetail(disease.classId),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HeaderCircleButton extends StatelessWidget {
  const _HeaderCircleButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Container(
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: AppColors.cardShadow,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Material(
          color: AppColors.surface,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: AppSpacing.minTouchTarget,
              height: AppSpacing.minTouchTarget,
              child: Tooltip(
                message: tooltip,
                child: Icon(icon, size: 22, color: AppColors.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiseaseListCard extends StatelessWidget {
  const _DiseaseListCard({
    required this.disease,
    required this.l10n,
    required this.onTap,
  });

  final DiseaseInfo disease;
  final AppLocalizations l10n;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final SeverityStyle style = severityStyleFor(l10n, disease.severity);

    return Container(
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
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: <Widget>[
                  Container(
                    width: AppSpacing.minTouchTarget,
                    height: AppSpacing.minTouchTarget,
                    decoration: BoxDecoration(
                      color: style.background,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.eco_rounded,
                      size: 22,
                      color: style.foreground,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(disease.nameId, style: AppTextStyles.title),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          disease.nameCommon,
                          style: AppTextStyles.caption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        SeverityBadge(
                          severity: disease.severity,
                          compact: true,
                        ),
                      ],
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
      ),
    );
  }
}

class _CatalogErrorCard extends StatelessWidget {
  const _CatalogErrorCard({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(message, textAlign: TextAlign.center, style: AppTextStyles.body),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    );
  }
}
