import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/result.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../domain/disease_info.dart';
import 'disease_providers.dart';
import 'widgets/severity_badge.dart';

/// `SCR-05`: Detailed disease information & handling screen (`FR-12`, `TC-14`).
class DiseaseDetailScreen extends ConsumerWidget {
  /// Creates a [DiseaseDetailScreen] for [classId].
  const DiseaseDetailScreen({super.key, required this.classId});

  /// Canonical class ID matching `assets/data/diseases.json`.
  final String classId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final AsyncValue<Result<DiseaseInfo, Failure>> diseaseAsync = ref.watch(
      diseaseByIdProvider(classId),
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
          tooltip: l10n.resultBackButton,
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
        ),
        title: Text(l10n.diseaseInfoTitle, style: AppTextStyles.title),
      ),
      body: diseaseAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.hotPink),
        ),
        error: (Object error, StackTrace stackTrace) => _MissingEntryView(
          l10n: l10n,
          className: localizedClassName(l10n, classId),
          onBack: () => context.pop(),
        ),
        data: (Result<DiseaseInfo, Failure> result) {
          return result.when(
            failure: (Failure _) => _MissingEntryView(
              l10n: l10n,
              className: localizedClassName(l10n, classId),
              onBack: () => context.pop(),
            ),
            success: (DiseaseInfo disease) =>
                _DiseaseDetailContent(disease: disease, l10n: l10n),
          );
        },
      ),
    );
  }
}

class _DiseaseDetailContent extends StatelessWidget {
  const _DiseaseDetailContent({required this.disease, required this.l10n});

  final DiseaseInfo disease;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final double bottomPad =
        MediaQuery.paddingOf(context).bottom + AppSpacing.xxxl;

    return SingleChildScrollView(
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
                SeverityBadge(severity: disease.severity),
                const SizedBox(height: AppSpacing.md),
                Text(disease.nameId, style: AppTextStyles.h1),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  disease.nameCommon,
                  style: AppTextStyles.title.copyWith(
                    color: AppColors.sand.withAlpha(0xB8),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  disease.pathogen,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.sand.withAlpha(0xB8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          _BulletSectionCard(
            title: l10n.diseaseSectionSymptoms,
            icon: Icons.visibility_outlined,
            items: disease.symptoms,
          ),
          const SizedBox(height: AppSpacing.cardGap),
          _SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _SectionHeader(
                  icon: Icons.biotech_outlined,
                  title: l10n.diseaseSectionCause,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(disease.cause, style: AppTextStyles.body),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          _BulletSectionCard(
            title: l10n.diseaseSectionTreatment,
            icon: Icons.healing_outlined,
            items: disease.treatment,
            numbered: true,
          ),
          const SizedBox(height: AppSpacing.cardGap),
          _BulletSectionCard(
            title: l10n.diseaseSectionPrevention,
            icon: Icons.shield_outlined,
            items: disease.prevention,
          ),
          const SizedBox(height: AppSpacing.cardGap),
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.hotPink,
              borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 20,
                      color: AppColors.charcoal,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        l10n.diseaseSectionSeeExpert,
                        style: AppTextStyles.title.copyWith(
                          color: AppColors.charcoal,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  disease.seeExpertWhen,
                  style: AppTextStyles.body.copyWith(color: AppColors.charcoal),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.cardGap),
          _SurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _SectionHeader(
                  icon: Icons.menu_book_outlined,
                  title: l10n.diseaseSectionSources,
                ),
                const SizedBox(height: AppSpacing.md),
                for (int i = 0; i < disease.sources.length; i++) ...<Widget>[
                  if (i > 0) const SizedBox(height: AppSpacing.sm),
                  Text(
                    disease.sources[i].title,
                    style: AppTextStyles.body.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(disease.sources[i].url, style: AppTextStyles.caption),
                ],
                const SizedBox(height: AppSpacing.lg),
                Divider(color: AppColors.sand.withAlpha(0x38), height: 1),
                const SizedBox(height: AppSpacing.lg),
                Text(l10n.diseaseDisclaimerNote, style: AppTextStyles.caption),
              ],
            ),
          ),
        ],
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Icon(icon, size: 20, color: AppColors.sand),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(title, style: AppTextStyles.title)),
      ],
    );
  }
}

class _BulletSectionCard extends StatelessWidget {
  const _BulletSectionCard({
    required this.title,
    required this.icon,
    required this.items,
    this.numbered = false,
  });

  final String title;
  final IconData icon;
  final List<String> items;
  final bool numbered;

  @override
  Widget build(BuildContext context) {
    return _SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _SectionHeader(icon: icon, title: title),
          const SizedBox(height: AppSpacing.md),
          for (int i = 0; i < items.length; i++) ...<Widget>[
            if (i > 0) const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SizedBox(
                  width: AppSpacing.xl,
                  child: Text(
                    numbered ? '${i + 1}.' : '•',
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.sand.withAlpha(0xB8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(child: Text(items[i], style: AppTextStyles.body)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MissingEntryView extends StatelessWidget {
  const _MissingEntryView({
    required this.l10n,
    required this.className,
    required this.onBack,
  });

  final AppLocalizations l10n;
  final String className;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.screenPadding),
        child: _SurfaceCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                size: 36,
                color: AppColors.sand.withAlpha(0xB8),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                l10n.diseaseMissingTitle,
                textAlign: TextAlign.center,
                style: AppTextStyles.title,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.diseaseMissingBody(className),
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppColors.sand.withAlpha(0xB8),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: onBack,
                child: Text(l10n.resultBackButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
