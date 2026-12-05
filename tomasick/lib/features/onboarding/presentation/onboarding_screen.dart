import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_logo_mark.dart';
import '../../../../core/widgets/slide_to_start_button.dart';
import '../../scan/presentation/camera_permission_controller.dart';
import 'onboarding_controller.dart';
import 'widgets/tomato_onboarding_art.dart';

/// `SCR-01`: Three-slide first-run onboarding and disclaimer flow (`FR-14`, `TC-16`).
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Creates [OnboardingScreen].
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const int _slideCount = 3;

  late final PageController _pageController;
  int _currentPage = 0;
  bool _isCompleting = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int index) async {
    if (index < 0 || index >= _slideCount) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
      return;
    }
    await _pageController.animateToPage(
      index,
      duration: AppSpacing.transitionDuration,
      curve: Curves.easeOut,
    );
  }

  Future<void> _finishOnboarding() async {
    if (_isCompleting) return;
    setState(() => _isCompleting = true);

    try {
      await ref
          .read(cameraPermissionControllerProvider.notifier)
          .requestPermission();
    } catch (_) {
      // Denied or unavailable camera permission is handled in SCR-02/SCR-08.
    }

    await ref.read(onboardingControllerProvider.notifier).completeOnboarding();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final EdgeInsets mediaPadding = MediaQuery.paddingOf(context);
    final double topHeaderClearance = mediaPadding.top + 64;
    final double bottomClearance =
        mediaPadding.bottom + AppSpacing.primaryButtonHeight + AppSpacing.xxl;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        fit: StackFit.expand,
        children: <Widget>[
          PageView(
            controller: _pageController,
            onPageChanged: (int page) {
              setState(() => _currentPage = page);
            },
            children: <Widget>[
              _OnboardingSlidePage(
                topHeaderClearance: topHeaderClearance,
                bottomClearance: bottomClearance,
                titleBefore: l10n.onboardingSlide1TitleBefore,
                titleAfter: l10n.onboardingSlide1TitleAfter,
                body: l10n.onboardingSlide1Body,
                hero: TomatoSlide1Hero(
                  l10n: l10n,
                  bottomClearance: bottomClearance,
                ),
              ),
              _OnboardingSlidePage(
                topHeaderClearance: topHeaderClearance,
                bottomClearance: bottomClearance,
                titleBefore: l10n.onboardingSlide2TitleBefore,
                titleAfter: l10n.onboardingSlide2TitleAfter,
                body: l10n.onboardingSlide2Body,
                hero: TomatoSlide2Hero(
                  l10n: l10n,
                  bottomClearance: bottomClearance,
                ),
              ),
              _OnboardingSlidePage(
                topHeaderClearance: topHeaderClearance,
                bottomClearance: bottomClearance,
                titleBefore: l10n.onboardingSlide3TitleBefore,
                titleAfter: l10n.onboardingSlide3TitleAfter,
                body: l10n.onboardingSlide3Body,
                hero: TomatoSlide3Hero(
                  l10n: l10n,
                  bottomClearance: bottomClearance,
                ),
              ),
            ],
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ColoredBox(
              color: AppColors.background,
              child: SafeArea(
                bottom: false,
                child: _TopOnboardingBar(
                  appTitle: l10n.appTitle,
                  currentStep: _currentPage + 1,
                  totalSteps: _slideCount,
                  progressSemantic: l10n.onboardingProgressSemantic(
                    _currentPage + 1,
                    _slideCount,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.sm,
                  AppSpacing.screenPadding,
                  AppSpacing.lg,
                ),
                child: Row(
                  children: <Widget>[
                    if (_currentPage > 0) ...<Widget>[
                      DecoratedBox(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          boxShadow: <BoxShadow>[
                            BoxShadow(
                              color: AppColors.navShadow,
                              blurRadius: 16,
                              offset: Offset(0, 6),
                            ),
                          ],
                        ),
                        child: IconButton(
                          onPressed: _isCompleting
                              ? null
                              : () => _goToPage(_currentPage - 1),
                          tooltip: l10n.onboardingBackSemantic,
                          style: IconButton.styleFrom(
                            backgroundColor: AppColors.surface,
                            foregroundColor: AppColors.ink,
                            minimumSize: const Size(
                              AppSpacing.primaryButtonHeight,
                              AppSpacing.primaryButtonHeight,
                            ),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded, size: 22),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                    ],
                    Expanded(
                      child: _currentPage < _slideCount - 1
                          ? DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  AppSpacing.radiusPill,
                                ),
                                boxShadow: const <BoxShadow>[
                                  BoxShadow(
                                    color: AppColors.navShadow,
                                    blurRadius: 16,
                                    offset: Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: FilledButton(
                                onPressed: () => _goToPage(_currentPage + 1),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(
                                    AppSpacing.minTouchTarget,
                                    AppSpacing.primaryButtonHeight,
                                  ),
                                ),
                                child: Text(l10n.onboardingNextButton),
                              ),
                            )
                          : SlideToStartButton(
                              label: l10n.onboardingStartButton,
                              semanticLabel: l10n.onboardingStartSemantic,
                              enabled: !_isCompleting,
                              onComplete: _finishOnboarding,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopOnboardingBar extends StatelessWidget {
  const _TopOnboardingBar({
    required this.appTitle,
    required this.currentStep,
    required this.totalSteps,
    required this.progressSemantic,
  });

  final String appTitle;
  final int currentStep;
  final int totalSteps;
  final String progressSemantic;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.lg,
        AppSpacing.screenPadding,
        AppSpacing.sm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const AppLogoMark(size: 36, borderRadius: AppSpacing.md),
              const SizedBox(width: AppSpacing.sm),
              Text(appTitle, style: AppTextStyles.title),
            ],
          ),
          Semantics(
            label: progressSemantic,
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (int i = 0; i < totalSteps; i++) ...<Widget>[
                    Container(
                      width: AppSpacing.xxl,
                      height: AppSpacing.xs + 2,
                      decoration: BoxDecoration(
                        color: i < currentStep
                            ? AppColors.primary
                            : AppColors.divider,
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                      ),
                    ),
                    if (i + 1 < totalSteps)
                      const SizedBox(width: AppSpacing.xs),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnboardingSlidePage extends StatelessWidget {
  const _OnboardingSlidePage({
    required this.topHeaderClearance,
    required this.bottomClearance,
    required this.titleBefore,
    required this.titleAfter,
    required this.body,
    required this.hero,
  });

  final double topHeaderClearance;
  final double bottomClearance;
  final String titleBefore;
  final String titleAfter;
  final String body;
  final Widget hero;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: <Widget>[
        SliverToBoxAdapter(
          child: ColoredBox(
            color: AppColors.background,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                topHeaderClearance,
                AppSpacing.screenPadding,
                AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Semantics(
                    header: true,
                    label: '$titleBefore$titleAfter',
                    excludeSemantics: true,
                    child: Text.rich(
                      TextSpan(
                        style: AppTextStyles.display,
                        children: <InlineSpan>[
                          TextSpan(text: titleBefore),
                          const WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: Padding(
                              padding: EdgeInsets.only(right: AppSpacing.xs),
                              child: AppLogoMark(
                                size: AppSpacing.xxxl,
                                borderRadius: AppSpacing.sm,
                              ),
                            ),
                          ),
                          TextSpan(text: titleAfter),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    body,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: SizedBox(height: 340 + bottomClearance, child: hero),
        ),
      ],
    );
  }
}
