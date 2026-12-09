import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_logo_mark.dart';

/// Maps [value] into `[0.0, 1.0]` across `[start, end]`.
double scrollWindow(double value, double start, double end) {
  if (end <= start) {
    return value >= end ? 1.0 : 0.0;
  }
  return ((value - start) / (end - start)).clamp(0.0, 1.0);
}

List<String> _tokenizeWords(String text) {
  if (text.isEmpty) return const <String>[];
  final List<String> tokens = RegExp(r'\s*\S+\s*')
      .allMatches(text)
      .map((RegExpMatch m) => m.group(0)!)
      .toList();
  if (tokens.isEmpty) {
    return <String>[text];
  }
  return tokens;
}

double _tokenRevealProgress({
  required int index,
  required int totalCount,
  required double revealProgress,
  required double windowWidth,
  required bool disableAnimations,
}) {
  if (disableAnimations || revealProgress >= 0.999) {
    return 1.0;
  }
  if (revealProgress <= 0.0) {
    return 0.0;
  }
  final double maxStart = (1.0 - windowWidth).clamp(0.0, 1.0);
  final double tokenStart = totalCount <= 1
      ? 0.0
      : (index / (totalCount - 1)) * maxStart;
  final double raw = ((revealProgress - tokenStart) / windowWidth).clamp(
    0.0,
    1.0,
  );
  return Curves.easeOut.transform(raw);
}

/// Editorial display headline with inline [AppLogoMark] whose words illuminate
/// sequentially as [revealProgress] advances from `0.0` to `1.0`.
class ScrollRevealDisplayTitle extends StatelessWidget {
  /// Creates a [ScrollRevealDisplayTitle].
  const ScrollRevealDisplayTitle({
    super.key,
    required this.titleBefore,
    required this.titleAfter,
    required this.revealProgress,
    this.disableAnimations = false,
    this.inlineLogoSize = AppSpacing.xxxl,
    this.inlineLogoRadius = AppSpacing.sm,
  });

  /// Headline copy appearing before the inline brand mark.
  final String titleBefore;

  /// Headline copy appearing after the inline brand mark.
  final String titleAfter;

  /// Normalized reveal progress in `[0.0, 1.0]`.
  final double revealProgress;

  /// Whether reduced-motion mode skips progressive fading and scaling.
  final bool disableAnimations;

  /// Square dimension of the inline [AppLogoMark].
  final double inlineLogoSize;

  /// Corner radius of the inline [AppLogoMark].
  final double inlineLogoRadius;

  static const double _windowWidth = 0.28;

  @override
  Widget build(BuildContext context) {
    final List<String> beforeTokens = _tokenizeWords(titleBefore);
    final List<String> afterTokens = _tokenizeWords(titleAfter);
    final int totalCount = beforeTokens.length + 1 + afterTokens.length;
    final Color baseColor = AppColors.sand.withAlpha(40);

    final int logoSlotIndex = beforeTokens.length;
    final double logoT = _tokenRevealProgress(
      index: logoSlotIndex,
      totalCount: totalCount,
      revealProgress: revealProgress,
      windowWidth: _windowWidth,
      disableAnimations: disableAnimations,
    );

    final List<InlineSpan> spans = <InlineSpan>[
      for (int i = 0; i < beforeTokens.length; i++)
        TextSpan(
          text: beforeTokens[i],
          style: TextStyle(
            color: Color.lerp(
              baseColor,
              AppColors.sand,
              _tokenRevealProgress(
                index: i,
                totalCount: totalCount,
                revealProgress: revealProgress,
                windowWidth: _windowWidth,
                disableAnimations: disableAnimations,
              ),
            ),
          ),
        ),
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Opacity(
          opacity: (0.22 + 0.78 * logoT).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.84 + 0.16 * logoT,
            child: Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: AppLogoMark(
                size: inlineLogoSize,
                borderRadius: inlineLogoRadius,
              ),
            ),
          ),
        ),
      ),
      for (int i = 0; i < afterTokens.length; i++)
        TextSpan(
          text: afterTokens[i],
          style: TextStyle(
            color: Color.lerp(
              baseColor,
              AppColors.sand,
              _tokenRevealProgress(
                index: logoSlotIndex + 1 + i,
                totalCount: totalCount,
                revealProgress: revealProgress,
                windowWidth: _windowWidth,
                disableAnimations: disableAnimations,
              ),
            ),
          ),
        ),
    ];

    return Semantics(
      header: true,
      label: '$titleBefore$titleAfter',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: Text.rich(
          TextSpan(style: AppTextStyles.display, children: spans),
        ),
      ),
    );
  }
}

/// Body paragraph whose words illuminate sequentially from [baseColor] to
/// [revealedColor] as [revealProgress] advances from `0.0` to `1.0`.
class ScrollRevealParagraph extends StatelessWidget {
  /// Creates a [ScrollRevealParagraph].
  const ScrollRevealParagraph({
    super.key,
    required this.text,
    required this.revealProgress,
    required this.baseColor,
    required this.revealedColor,
    this.disableAnimations = false,
    this.style = AppTextStyles.body,
  });

  /// Paragraph text to tokenize and reveal word by word.
  final String text;

  /// Normalized reveal progress in `[0.0, 1.0]`.
  final double revealProgress;

  /// Unrevealed resting word color.
  final Color baseColor;

  /// Fully illuminated word color.
  final Color revealedColor;

  /// Whether reduced-motion mode renders immediately at [revealedColor].
  final bool disableAnimations;

  /// Base typography style for the paragraph.
  final TextStyle style;

  static const double _windowWidth = 0.30;

  @override
  Widget build(BuildContext context) {
    final List<String> tokens = _tokenizeWords(text);

    return RepaintBoundary(
      child: Text.rich(
        TextSpan(
          style: style,
          children: <InlineSpan>[
            for (int i = 0; i < tokens.length; i++)
              TextSpan(
                text: tokens[i],
                style: TextStyle(
                  color: Color.lerp(
                    baseColor,
                    revealedColor,
                    _tokenRevealProgress(
                      index: i,
                      totalCount: tokens.length,
                      revealProgress: revealProgress,
                      windowWidth: _windowWidth,
                      disableAnimations: disableAnimations,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
