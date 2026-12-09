import 'package:material_ui/material_ui.dart';

import '../../app/l10n/app_localizations.dart';
import '../../app/nav_branch.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Floating 4-tab bottom navigation bar with center Scan FAB (`DESIGN.md` §4).
class FloatingBottomNav extends StatelessWidget {
  /// Creates the floating 4-tab bottom navigation bar.
  const FloatingBottomNav({
    super.key,
    required this.currentBranch,
    required this.onSelectBranch,
  });

  /// Active navigation shell branch.
  final NavBranch currentBranch;

  /// Called when a user selects one of the 5 navigation branches.
  final ValueChanged<NavBranch> onSelectBranch;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double bottomSafe = MediaQuery.paddingOf(context).bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.sm,
        AppSpacing.screenPadding,
        bottomSafe + AppSpacing.md,
      ),
      child: SizedBox(
        height: AppSpacing.navHeight + AppSpacing.navFabRaise,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: <Widget>[
            Container(
              height: AppSpacing.navHeight,
              decoration: BoxDecoration(
                color: AppColors.charcoal,
                borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
                border: Border.all(color: AppColors.sand.withAlpha(0x47)),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.charcoal.withAlpha(0x99),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _NavTabItem(
                      label: l10n.navHome,
                      icon: Icons.home_rounded,
                      selected: currentBranch == NavBranch.home,
                      onTap: () => onSelectBranch(NavBranch.home),
                    ),
                  ),
                  Expanded(
                    child: _NavTabItem(
                      label: l10n.navHistory,
                      icon: Icons.history_rounded,
                      selected: currentBranch == NavBranch.history,
                      onTap: () => onSelectBranch(NavBranch.history),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.navFabSize + AppSpacing.sm),
                  Expanded(
                    child: _NavTabItem(
                      label: l10n.navEncyclopedia,
                      icon: Icons.menu_book_rounded,
                      selected: currentBranch == NavBranch.encyclopedia,
                      onTap: () => onSelectBranch(NavBranch.encyclopedia),
                    ),
                  ),
                  Expanded(
                    child: _NavTabItem(
                      label: l10n.navAbout,
                      icon: Icons.info_outline_rounded,
                      selected: currentBranch == NavBranch.about,
                      onTap: () => onSelectBranch(NavBranch.about),
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              child: _CenterScanFab(
                label: l10n.navScan,
                semanticLabel: l10n.navScanSemantic,
                selected: currentBranch == NavBranch.scan,
                onTap: () => onSelectBranch(NavBranch.scan),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color foreground = selected
        ? AppColors.hotPink
        : AppColors.sand.withAlpha(0xB8);

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpacing.minTouchTarget,
            minHeight: AppSpacing.minTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(icon, size: 22, color: foreground),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: AppTextStyles.caption.copyWith(
                        color: foreground,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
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

class _CenterScanFab extends StatelessWidget {
  const _CenterScanFab({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color background = selected ? AppColors.hotPink : AppColors.sand;

    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: Material(
        color: background,
        shape: const CircleBorder(),
        elevation: 4,
        shadowColor: AppColors.charcoal.withAlpha(0x99),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: AppSpacing.navFabSize,
            height: AppSpacing.navFabSize,
            child: Tooltip(
              message: label,
              child: const Icon(
                Icons.center_focus_weak_rounded,
                size: 28,
                color: AppColors.charcoal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
