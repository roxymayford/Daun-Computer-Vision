import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/detection/localized_class_name.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../dashboard/presentation/dashboard_providers.dart';
import '../../domain/weather_models.dart';
import '../weather_providers.dart';
import 'weather_location_sheet.dart';

/// Optional Section 6 on `SCR-12` Beranda (`FR-31`, `TC-40`).
///
/// Silently renders `SizedBox.shrink()` when offline without cache, and
/// always supports equal Auto Detect and Manual City selection.
class WeatherRiskCard extends ConsumerWidget {
  /// Creates a [WeatherRiskCard].
  const WeatherRiskCard({super.key, this.onOpenDisease});

  /// Opens `SCR-05` Disease Detail when a related disease chip is tapped.
  final ValueChanged<String>? onOpenDisease;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<WeatherUiState> weatherAsync = ref.watch(
      weatherControllerProvider,
    );

    return weatherAsync.maybeWhen(
      data: (WeatherUiState state) => switch (state) {
        WeatherUiHidden() => const SizedBox.shrink(),
        WeatherUiPromptSetup() => const Padding(
          padding: EdgeInsets.only(bottom: AppSpacing.lg),
          child: _WeatherPromptCard(),
        ),
        WeatherUiLoaded(:final WeatherForecastSnapshot snapshot) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.lg),
          child: _WeatherLoadedCard(
            snapshot: snapshot,
            onOpenDisease: onOpenDisease,
          ),
        ),
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _WeatherPromptCard extends ConsumerStatefulWidget {
  const _WeatherPromptCard();

  @override
  ConsumerState<_WeatherPromptCard> createState() => _WeatherPromptCardState();
}

class _WeatherPromptCardState extends ConsumerState<_WeatherPromptCard> {
  bool _detecting = false;

  Future<void> _onAutoDetect(AppLocalizations l10n) async {
    if (_detecting) return;
    setState(() => _detecting = true);
    final res = await ref
        .read(weatherControllerProvider.notifier)
        .selectAutoLocation(autoLabel: l10n.weatherAutoLocationLabel);
    if (!mounted) return;
    setState(() => _detecting = false);

    if (!res.isSuccess) {
      await showWeatherLocationSheet(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return _WeatherCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.cloud_outlined,
                size: 20,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(l10n.weatherSetupTitle, style: AppTextStyles.title),
              ),
              _ForecastTag(label: l10n.weatherForecastBadge),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.weatherSetupSubtitle,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _detecting ? null : () => _onAutoDetect(l10n),
                  icon: const Icon(Icons.my_location_rounded, size: 18),
                  label: Text(l10n.weatherAutoDetectButton),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => showWeatherLocationSheet(
                    context,
                    focusManualSearch: true,
                  ),
                  icon: const Icon(Icons.location_city_rounded, size: 18),
                  label: Text(l10n.weatherManualCityButton),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.weatherAttribution, style: AppTextStyles.caption),
        ],
      ),
    );
  }
}

class _WeatherLoadedCard extends ConsumerWidget {
  const _WeatherLoadedCard({required this.snapshot, this.onOpenDisease});

  final WeatherForecastSnapshot snapshot;
  final ValueChanged<String>? onOpenDisease;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final WeatherRisk risk = snapshot.risk;
    final ({Color bg, Color fg, String label}) riskStyle = _riskStyle(
      l10n,
      risk.level,
    );

    final int hoursAgo = ref
        .watch(dashboardNowProvider)()
        .toUtc()
        .difference(snapshot.fetchedAt.toUtc())
        .inHours;

    return _WeatherCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Row(
                  children: <Widget>[
                    Text(l10n.weatherCardTitle, style: AppTextStyles.title),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: riskStyle.bg,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                      child: Text(
                        riskStyle.label,
                        style: AppTextStyles.caption.copyWith(
                          color: riskStyle.fg,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _ForecastTag(label: l10n.weatherForecastBadge),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              ActionChip(
                avatar: Icon(
                  snapshot.location.mode == WeatherLocationMode.auto
                      ? Icons.my_location_rounded
                      : Icons.location_city_rounded,
                  size: 16,
                  color: AppColors.onPrimary,
                ),
                label: Text(
                  '${snapshot.location.label} · ${l10n.weatherChangeLocationButton}',
                ),
                onPressed: () => showWeatherLocationSheet(context),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(_reasonText(l10n, risk.reason), style: AppTextStyles.body),
          const SizedBox(height: AppSpacing.xs),
          Text(
            l10n.weatherMetricsSummary(
              risk.maxDailyAvgHumidity.round(),
              risk.rainyDaysCount,
            ),
            style: AppTextStyles.caption,
          ),
          if (snapshot.isStale) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            Text(
              hoursAgo < 1
                  ? l10n.weatherStaleUpdatedRecent
                  : l10n.weatherStaleUpdatedHours(hoursAgo),
              style: AppTextStyles.caption,
            ),
          ],
          if (risk.relatedClassIds.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            Text(
              l10n.weatherRelatedDiseasesLabel,
              style: AppTextStyles.caption,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: <Widget>[
                for (final String classId in risk.relatedClassIds)
                  ActionChip(
                    label: Text(localizedClassName(l10n, classId)),
                    onPressed: onOpenDisease == null
                        ? null
                        : () => onOpenDisease!(classId),
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(l10n.weatherAttribution, style: AppTextStyles.caption),
        ],
      ),
    );
  }

  static ({Color bg, Color fg, String label}) _riskStyle(
    AppLocalizations l10n,
    WeatherRiskLevel level,
  ) {
    return switch (level) {
      WeatherRiskLevel.high => (
        bg: AppColors.tomatoContainer,
        fg: AppColors.onTomatoContainer,
        label: l10n.weatherRiskHigh,
      ),
      WeatherRiskLevel.medium => (
        bg: AppColors.amberContainer,
        fg: AppColors.onAmber,
        label: l10n.weatherRiskMedium,
      ),
      WeatherRiskLevel.low => (
        bg: AppColors.primaryContainer,
        fg: AppColors.onPrimary,
        label: l10n.weatherRiskLow,
      ),
    };
  }

  static String _reasonText(AppLocalizations l10n, WeatherRiskReason reason) {
    return switch (reason) {
      WeatherRiskReason.highHumidityRainStreak => l10n.weatherReasonHigh,
      WeatherRiskReason.mediumHumidityAndRain => l10n.weatherReasonMediumBoth,
      WeatherRiskReason.mediumHumidity => l10n.weatherReasonMediumHumidity,
      WeatherRiskReason.mediumRain => l10n.weatherReasonMediumRain,
      WeatherRiskReason.lowNormal => l10n.weatherReasonLow,
    };
  }
}

class _WeatherCardShell extends StatelessWidget {
  const _WeatherCardShell({required this.child});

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

class _ForecastTag extends StatelessWidget {
  const _ForecastTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(label, style: AppTextStyles.caption),
    );
  }
}
