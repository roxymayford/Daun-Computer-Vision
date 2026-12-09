import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Opens `SCR-03` Photo Tips bottom sheet (`FR-15`, `TC-17`).
Future<void> showPhotoTipsSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) => const PhotoTipsSheet(),
  );
}

enum _TipKind { frame, distance, light, steady }

/// `SCR-03`: Bottom sheet containing 4 tomato-leaf photography tips (`DESIGN.md` §5).
class PhotoTipsSheet extends StatelessWidget {
  /// Creates [PhotoTipsSheet].
  const PhotoTipsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double maxHeight = MediaQuery.sizeOf(context).height * 0.85;

    final List<({String title, String body, _TipKind kind})> tips =
        <({String title, String body, _TipKind kind})>[
          (
            title: l10n.photoTipFrameTitle,
            body: l10n.photoTipFrameBody,
            kind: _TipKind.frame,
          ),
          (
            title: l10n.photoTipDistanceTitle,
            body: l10n.photoTipDistanceBody,
            kind: _TipKind.distance,
          ),
          (
            title: l10n.photoTipLightTitle,
            body: l10n.photoTipLightBody,
            kind: _TipKind.light,
          ),
          (
            title: l10n.photoTipSteadyTitle,
            body: l10n.photoTipSteadyBody,
            kind: _TipKind.steady,
          ),
        ];

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.charcoal,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppSpacing.radiusSheetTop),
          ),
          border: Border.all(color: AppColors.sand.withAlpha(0x47)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenPadding,
              AppSpacing.md,
              AppSpacing.screenPadding,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Center(
                  child: Container(
                    width: AppSpacing.xxxl + AppSpacing.sm,
                    height: AppSpacing.xs,
                    decoration: BoxDecoration(
                      color: AppColors.sand.withAlpha(0x38),
                      borderRadius: BorderRadius.circular(
                        AppSpacing.radiusPill,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    Expanded(
                      child: Text(l10n.photoTipsTitle, style: AppTextStyles.h2),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      tooltip: l10n.photoTipsCloseSemantic,
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.sand.withAlpha(0x1F),
                        foregroundColor: AppColors.sand,
                        minimumSize: const Size(
                          AppSpacing.minTouchTarget,
                          AppSpacing.minTouchTarget,
                        ),
                      ),
                      icon: const Icon(Icons.close_rounded, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  l10n.photoTipsSubtitle,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.sand.withAlpha(0xB8),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (int i = 0; i < tips.length; i++) ...<Widget>[
                          _TipCard(
                            title: tips[i].title,
                            body: tips[i].body,
                            kind: tips[i].kind,
                          ),
                          if (i + 1 < tips.length)
                            const SizedBox(height: AppSpacing.cardGap),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.photoTipsDoneButton),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.title, required this.body, required this.kind});

  final String title;
  final String body;
  final _TipKind kind;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.sand.withAlpha(0x1F),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _TipTomatoBadge(kind: kind),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: AppTextStyles.body.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.sand,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  body,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.sand.withAlpha(0xB8),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TipTomatoBadge extends StatelessWidget {
  const _TipTomatoBadge({required this.kind});

  final _TipKind kind;

  @override
  Widget build(BuildContext context) {
    final IconData overlayIcon = switch (kind) {
      _TipKind.frame => Icons.crop_free_rounded,
      _TipKind.distance => Icons.center_focus_strong_rounded,
      _TipKind.light => Icons.wb_sunny_outlined,
      _TipKind.steady => Icons.pan_tool_alt_outlined,
    };

    return Container(
      width: AppSpacing.minTouchTarget,
      height: AppSpacing.minTouchTarget,
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSmallCard),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          CustomPaint(
            size: const Size.square(AppSpacing.xxxl),
            painter: _MiniTomatoLeafPainter(kind: kind),
          ),
          Positioned(
            right: AppSpacing.xs,
            bottom: AppSpacing.xs,
            child: Container(
              width: 18,
              height: 18,
              decoration: const BoxDecoration(
                color: AppColors.charcoal,
                shape: BoxShape.circle,
              ),
              child: Icon(overlayIcon, size: 12, color: AppColors.sand),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniTomatoLeafPainter extends CustomPainter {
  const _MiniTomatoLeafPainter({required this.kind});

  final _TipKind kind;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint leafFill = Paint()
      ..color = AppColors.hotPink
      ..style = PaintingStyle.fill;
    final Paint veinStroke = Paint()
      ..color = AppColors.charcoal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    // Stylized serrated tomato leaflet silhouette.
    final Path leaf = Path()
      ..moveTo(w * 0.50, h * 0.14)
      ..quadraticBezierTo(w * 0.72, h * 0.24, w * 0.78, h * 0.44)
      ..lineTo(w * 0.68, h * 0.48)
      ..quadraticBezierTo(w * 0.78, h * 0.62, w * 0.68, h * 0.78)
      ..quadraticBezierTo(w * 0.56, h * 0.84, w * 0.50, h * 0.82)
      ..quadraticBezierTo(w * 0.44, h * 0.84, w * 0.32, h * 0.78)
      ..quadraticBezierTo(w * 0.22, h * 0.62, w * 0.32, h * 0.48)
      ..lineTo(w * 0.22, h * 0.44)
      ..quadraticBezierTo(w * 0.28, h * 0.24, w * 0.50, h * 0.14)
      ..close();

    canvas.drawPath(leaf, leafFill);

    // Midrib and two side veins.
    canvas.drawLine(
      Offset(w * 0.50, h * 0.24),
      Offset(w * 0.50, h * 0.88),
      veinStroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.48),
      Offset(w * 0.36, h * 0.38),
      veinStroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.62),
      Offset(w * 0.64, h * 0.52),
      veinStroke,
    );

    if (kind == _TipKind.frame) {
      final Paint bracket = Paint()
        ..color = AppColors.charcoal.withAlpha(170)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(w * 0.12, h * 0.28),
        Offset(w * 0.12, h * 0.12),
        bracket,
      );
      canvas.drawLine(
        Offset(w * 0.12, h * 0.12),
        Offset(w * 0.28, h * 0.12),
        bracket,
      );
      canvas.drawLine(
        Offset(w * 0.88, h * 0.28),
        Offset(w * 0.88, h * 0.12),
        bracket,
      );
      canvas.drawLine(
        Offset(w * 0.88, h * 0.12),
        Offset(w * 0.72, h * 0.12),
        bracket,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MiniTomatoLeafPainter oldDelegate) =>
      oldDelegate.kind != kind;
}
