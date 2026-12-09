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
import 'widgets/scroll_text_reveal.dart';
import 'widgets/tomato_onboarding_art.dart';

/// `SCR-01`: Three-chapter scrollytelling onboarding and disclaimer flow (`FR-14`, `TC-16`).
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Creates [OnboardingScreen].
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  static const int _slideCount = 3;

  late final ScrollController _scrollController;
  late final AnimationController _entranceController;
  double _chapterExtent = 480.0;
  bool _isCompleting = false;
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (disableAnimations) {
      _entranceController.value = 1.0;
    } else if (!_entranceController.isAnimating &&
        _entranceController.value == 0.0) {
      _entranceController.forward();
    }

    if (!_precached) {
      _precached = true;
      for (final String asset in const <String>[
        'assets/images/onboarding_hero_1.jpg',
        'assets/images/onboarding_hero_2.jpg',
        'assets/images/onboarding_hero_3.jpg',
      ]) {
        precacheImage(AssetImage(asset), context, onError: (_, _) {});
      }
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _goToChapter(int index) async {
    if (index < 0 || index >= _slideCount || !_scrollController.hasClients) {
      return;
    }
    final double target = (index * _chapterExtent).clamp(
      0.0,
      _scrollController.position.maxScrollExtent,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      _scrollController.jumpTo(target);
      return;
    }
    await _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 680),
      curve: Curves.easeInOutCubic,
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
    final bool disableAnimations = MediaQuery.disableAnimationsOf(context);
    final double topHeaderClearance = mediaPadding.top + 64;
    final double bottomClearance =
        mediaPadding.bottom + AppSpacing.primaryButtonHeight + AppSpacing.xxl;

    return Scaffold(
      backgroundColor: AppColors.charcoal,
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double viewportHeight = constraints.maxHeight;
          final double chapterExtent = (viewportHeight * 0.72).clamp(
            420.0,
            620.0,
          );
          _chapterExtent = chapterExtent;
          final double totalScrollHeight =
              viewportHeight + (_slideCount - 1) * chapterExtent;
          final double minHeaderHeight = MediaQuery.textScalerOf(context)
              .scale(148)
              .clamp(148.0, viewportHeight * 0.44);

          return AnimatedBuilder(
            animation: Listenable.merge(<Listenable>[
              _scrollController,
              _entranceController,
            ]),
            builder: (BuildContext context, Widget? _) {
              final double progress =
                  (_scrollController.hasClients && chapterExtent > 0)
                  ? (_scrollController.offset / chapterExtent).clamp(0.0, 2.0)
                  : 0.0;
              final int activeStep = progress < 0.5
                  ? 0
                  : (progress < 1.5 ? 1 : 2);
              final double scrollHintOpacity = disableAnimations
                  ? 0.0
                  : (1.0 -
                            Curves.easeOut.transform(
                              scrollWindow(progress, 0.02, 0.14),
                            )) *
                        _entranceController.value;

              return Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      SizedBox(height: topHeaderClearance),
                      _ScrollytellingHeaderStage(
                        l10n: l10n,
                        progress: progress,
                        activeStep: activeStep,
                        initialEntrance: _entranceController.value,
                        minHeaderHeight: minHeaderHeight,
                        disableAnimations: disableAnimations,
                      ),
                      Expanded(
                        child: ScrollytellingPhotoStage(
                          l10n: l10n,
                          progress: progress,
                          initialEntrance: _entranceController.value,
                          bottomClearance: bottomClearance,
                          disableAnimations: disableAnimations,
                        ),
                      ),
                    ],
                  ),
                  Positioned.fill(
                    child: ExcludeSemantics(
                      child: SingleChildScrollView(
                        key: const ValueKey<String>(
                          'onboarding_scrollytelling_scroll',
                        ),
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        child: SizedBox(
                          width: double.infinity,
                          height: totalScrollHeight,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: ColoredBox(
                      color: AppColors.charcoal,
                      child: SafeArea(
                        bottom: false,
                        child: _TopOnboardingBar(
                          appTitle: l10n.appTitle,
                          progress: progress,
                          activeStep: activeStep,
                          totalSteps: _slideCount,
                          disableAnimations: disableAnimations,
                          progressSemantic: l10n.onboardingProgressSemantic(
                            activeStep + 1,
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (scrollHintOpacity > 0.01)
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.sm,
                              ),
                              child: IgnorePointer(
                                child: ExcludeSemantics(
                                  child: Opacity(
                                    opacity: scrollHintOpacity.clamp(0.0, 1.0),
                                    child: _ScrollHintPill(
                                      label: l10n.onboardingScrollHint,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              AppSpacing.screenPadding,
                              AppSpacing.sm,
                              AppSpacing.screenPadding,
                              AppSpacing.lg,
                            ),
                            child: Row(
                              children: <Widget>[
                                if (activeStep > 0) ...<Widget>[
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: <BoxShadow>[
                                        BoxShadow(
                                          color: AppColors.charcoal.withAlpha(
                                            0x99,
                                          ),
                                          blurRadius: 16,
                                          offset: const Offset(0, 6),
                                        ),
                                      ],
                                    ),
                                    child: IconButton(
                                      onPressed: _isCompleting
                                          ? null
                                          : () => _goToChapter(activeStep - 1),
                                      tooltip: l10n.onboardingBackSemantic,
                                      style: IconButton.styleFrom(
                                        backgroundColor: AppColors.charcoal,
                                        foregroundColor: AppColors.sand,
                                        side: BorderSide(
                                          color: AppColors.sand.withAlpha(0x47),
                                        ),
                                        minimumSize: const Size(
                                          AppSpacing.primaryButtonHeight,
                                          AppSpacing.primaryButtonHeight,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.arrow_back_rounded,
                                        size: 22,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.md),
                                ],
                                Expanded(
                                  child: activeStep < _slideCount - 1
                                      ? DecoratedBox(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              AppSpacing.radiusPill,
                                            ),
                                            boxShadow: <BoxShadow>[
                                              BoxShadow(
                                                color: AppColors.charcoal
                                                    .withAlpha(0x99),
                                                blurRadius: 16,
                                                offset: const Offset(0, 6),
                                              ),
                                            ],
                                          ),
                                          child: FilledButton(
                                            onPressed: () =>
                                                _goToChapter(activeStep + 1),
                                            style: FilledButton.styleFrom(
                                              minimumSize: const Size(
                                                AppSpacing.minTouchTarget,
                                                AppSpacing.primaryButtonHeight,
                                              ),
                                            ),
                                            child: Text(
                                              l10n.onboardingNextButton,
                                            ),
                                          ),
                                        )
                                      : SlideToStartButton(
                                          label: l10n.onboardingStartButton,
                                          semanticLabel:
                                              l10n.onboardingStartSemantic,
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
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ScrollytellingHeaderStage extends StatelessWidget {
  const _ScrollytellingHeaderStage({
    required this.l10n,
    required this.progress,
    required this.activeStep,
    required this.initialEntrance,
    required this.minHeaderHeight,
    required this.disableAnimations,
  });

  final AppLocalizations l10n;
  final double progress;
  final int activeStep;
  final double initialEntrance;
  final double minHeaderHeight;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final bool showChapter0 = disableAnimations
        ? activeStep == 0
        : progress < 0.42;
    final bool showChapter1 = disableAnimations
        ? activeStep == 1
        : (progress >= 0.42 && progress < 1.42);
    final bool showChapter2 = disableAnimations
        ? activeStep == 2
        : progress >= 1.42;

    return ColoredBox(
      color: AppColors.charcoal,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenPadding,
          AppSpacing.xs,
          AppSpacing.screenPadding,
          AppSpacing.md,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: minHeaderHeight),
          child: Stack(
            alignment: Alignment.topLeft,
            children: <Widget>[
              if (showChapter0) ...<Widget>[
                () {
                  final double exitT = disableAnimations
                      ? 0.0
                      : Curves.easeIn.transform(
                          scrollWindow(progress, 0.28, 0.42),
                        );
                  return _EditorialChapter(
                    titleBefore: l10n.onboardingSlide1TitleBefore,
                    titleAfter: l10n.onboardingSlide1TitleAfter,
                    body: l10n.onboardingSlide1Body,
                    titleRevealProgress: initialEntrance,
                    bodyRevealProgress: disableAnimations
                        ? 0.0
                        : scrollWindow(progress, 0.0, 0.24),
                    bodyBaseColor: AppColors.sand.withAlpha(0xB8),
                    bodyRevealedColor: disableAnimations
                        ? AppColors.sand.withAlpha(0xB8)
                        : AppColors.sand,
                    opacity: disableAnimations ? 1.0 : (1.0 - exitT),
                    dy: disableAnimations ? 0.0 : (-24.0 * exitT),
                    disableAnimations: disableAnimations,
                  );
                }(),
              ],
              if (showChapter1) ...<Widget>[
                () {
                  final double enterT = disableAnimations
                      ? 1.0
                      : Curves.easeOutCubic.transform(
                          scrollWindow(progress, 0.42, 0.60),
                        );
                  final double exitT = disableAnimations
                      ? 0.0
                      : Curves.easeIn.transform(
                          scrollWindow(progress, 1.24, 1.42),
                        );
                  return _EditorialChapter(
                    titleBefore: l10n.onboardingSlide2TitleBefore,
                    titleAfter: l10n.onboardingSlide2TitleAfter,
                    body: l10n.onboardingSlide2Body,
                    titleRevealProgress: scrollWindow(progress, 0.44, 0.74),
                    bodyRevealProgress: scrollWindow(progress, 0.54, 0.86),
                    bodyBaseColor: AppColors.sand.withAlpha(0x45),
                    bodyRevealedColor: AppColors.sand.withAlpha(0xB8),
                    opacity: (enterT * (1.0 - exitT)).clamp(0.0, 1.0),
                    dy: disableAnimations
                        ? 0.0
                        : ((1.0 - enterT) * 20.0 - exitT * 24.0),
                    disableAnimations: disableAnimations,
                  );
                }(),
              ],
              if (showChapter2) ...<Widget>[
                () {
                  final double enterT = disableAnimations
                      ? 1.0
                      : Curves.easeOutCubic.transform(
                          scrollWindow(progress, 1.42, 1.60),
                        );
                  return _EditorialChapter(
                    titleBefore: l10n.onboardingSlide3TitleBefore,
                    titleAfter: l10n.onboardingSlide3TitleAfter,
                    body: l10n.onboardingSlide3Body,
                    titleRevealProgress: scrollWindow(progress, 1.44, 1.74),
                    bodyRevealProgress: scrollWindow(progress, 1.54, 1.86),
                    bodyBaseColor: AppColors.sand.withAlpha(0x45),
                    bodyRevealedColor: AppColors.sand.withAlpha(0xB8),
                    opacity: enterT,
                    dy: disableAnimations ? 0.0 : (1.0 - enterT) * 20.0,
                    disableAnimations: disableAnimations,
                  );
                }(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EditorialChapter extends StatelessWidget {
  const _EditorialChapter({
    required this.titleBefore,
    required this.titleAfter,
    required this.body,
    required this.titleRevealProgress,
    required this.bodyRevealProgress,
    required this.bodyBaseColor,
    required this.bodyRevealedColor,
    required this.opacity,
    required this.dy,
    required this.disableAnimations,
  });

  final String titleBefore;
  final String titleAfter;
  final String body;
  final double titleRevealProgress;
  final double bodyRevealProgress;
  final Color bodyBaseColor;
  final Color bodyRevealedColor;
  final double opacity;
  final double dy;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    final Widget content = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ScrollRevealDisplayTitle(
          titleBefore: titleBefore,
          titleAfter: titleAfter,
          revealProgress: titleRevealProgress,
          disableAnimations: disableAnimations,
        ),
        const SizedBox(height: AppSpacing.md),
        ScrollRevealParagraph(
          text: body,
          revealProgress: bodyRevealProgress,
          baseColor: bodyBaseColor,
          revealedColor: bodyRevealedColor,
          disableAnimations: disableAnimations,
        ),
      ],
    );

    if (opacity >= 0.999 && dy.abs() < 0.01) {
      return content;
    }

    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.translate(offset: Offset(0, dy), child: content),
    );
  }
}

class _ScrollHintPill extends StatelessWidget {
  const _ScrollHintPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: AppColors.charcoal.withAlpha(235),
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.sand.withAlpha(0x47)),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.charcoal.withAlpha(0x99),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: AppColors.sand,
          ),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: AppColors.sand,
              fontWeight: FontWeight.w600,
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
    required this.progress,
    required this.activeStep,
    required this.totalSteps,
    required this.disableAnimations,
    required this.progressSemantic,
  });

  final String appTitle;
  final double progress;
  final int activeStep;
  final int totalSteps;
  final bool disableAnimations;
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
                    () {
                      final double fill = i == 0
                          ? 1.0
                          : (disableAnimations
                                ? (i <= activeStep ? 1.0 : 0.0)
                                : (progress - (i - 1)).clamp(0.0, 1.0));
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.radiusPill,
                        ),
                        child: Container(
                          width: AppSpacing.xxl,
                          height: AppSpacing.xs + 2,
                          color: AppColors.sand.withAlpha(0x38),
                          child: fill <= 0.001
                              ? null
                              : Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: FractionallySizedBox(
                                    widthFactor: fill,
                                    heightFactor: 1.0,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: AppColors.hotPink,
                                        borderRadius: BorderRadius.circular(
                                          AppSpacing.radiusPill,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      );
                    }(),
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
