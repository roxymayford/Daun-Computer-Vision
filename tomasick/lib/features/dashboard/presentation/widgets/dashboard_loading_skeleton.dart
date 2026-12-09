import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';

/// Lightweight placeholder skeleton shown while initial DB stream loads.
class DashboardLoadingSkeleton extends StatelessWidget {
  /// Creates a [DashboardLoadingSkeleton].
  const DashboardLoadingSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SkeletonBlock(height: 152),
        SizedBox(height: AppSpacing.cardGap),
        _SkeletonBlock(height: 120),
        SizedBox(height: AppSpacing.cardGap),
        _SkeletonBlock(height: 96),
      ],
    );
  }
}

class _SkeletonBlock extends StatelessWidget {
  const _SkeletonBlock({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: AppColors.charcoal,
        borderRadius: BorderRadius.circular(AppSpacing.radiusCard),
        border: Border.all(color: AppColors.sand.withAlpha(0x38)),
      ),
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Align(
        alignment: Alignment.topLeft,
        child: Container(
          width: 160,
          height: 16,
          decoration: BoxDecoration(
            color: AppColors.sand.withAlpha(0x1F),
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
          ),
        ),
      ),
    );
  }
}
