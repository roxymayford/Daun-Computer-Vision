import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../app/router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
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
    context.go(AppRoutes.scan);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _TopOnboardingBar(
              appTitle: l10n.appTitle,
              currentStep: _currentPage + 1,
              totalSteps: _slideCount,
              progressSemantic: l10n.onboardingProgressSemantic(
                _currentPage + 1,
                _slideCount,
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (int page) {
                  setState(() => _currentPage = page);
                },
                children: <Widget>[
                  _OnboardingSlidePage(
                    titleBefore: l10n.onboardingSlide1TitleBefore,
                    titleAfter: l10n.onboardingSlide1TitleAfter,
                    body: l10n.onboardingSlide1Body,
                    hero: TomatoSlide1Hero(l10n: l10n),
                  ),
                  _OnboardingSlidePage(
                    titleBefore: l10n.onboardingSlide2TitleBefore,
                    titleAfter: l10n.onboardingSlide2TitleAfter,
                    body: l10n.onboardingSlide2Body,
                    hero: TomatoSlide2Hero(l10n: l10n),
                  ),
                  _OnboardingSlidePage(
                    titleBefore: l10n.onboardingSlide3TitleBefore,
                    titleAfter: l10n.onboardingSlide3TitleAfter,
                    body: l10n.onboardingSlide3Body,
                    hero: TomatoSlide3Hero(l10n: l10n),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.md,
                AppSpacing.screenPadding,
                AppSpacing.lg,
              ),
              child: Row(
                children: <Widget>[
                  if (_currentPage > 0) ...<Widget>[
                    IconButton(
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
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: _currentPage < _slideCount - 1
                        ? FilledButton(
                            onPressed: () => _goToPage(_currentPage + 1),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(
                                AppSpacing.minTouchTarget,
                                AppSpacing.primaryButtonHeight,
                              ),
                            ),
                            child: Text(l10n.onboardingNextButton),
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
          ],
        ),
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
              Container(
                width: AppSpacing.xxxl + AppSpacing.xs,
                height: AppSpacing.xxxl + AppSpacing.xs,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: TomatoBrandMark(size: 20, color: AppColors.onPrimary),
                ),
              ),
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
    required this.titleBefore,
    required this.titleAfter,
    required this.body,
    required this.hero,
  });

  final String titleBefore;
  final String titleAfter;
  final String body;
  final Widget hero;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenPadding,
        AppSpacing.lg,
        AppSpacing.screenPadding,
        AppSpacing.lg,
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
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.xs),
                      child: Container(
                        width: AppSpacing.xxxl,
                        height: AppSpacing.xxxl,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: TomatoBrandMark(
                            size: 18,
                            color: AppColors.onPrimary,
                          ),
                        ),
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
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.xl),
          hero,
        ],
      ),
    );
  }
}
