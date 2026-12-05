import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Empty state card for `SCR-06` featuring a tomato-leaf illustration (`DESIGN.md` §2.3, §5).
class HistoryEmptyState extends StatelessWidget {
  /// Creates a [HistoryEmptyState].
  const HistoryEmptyState({super.key, required this.onGoToScan});

  /// Navigates to the Scan tab (`SCR-02`).
  final VoidCallback onGoToScan;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.xxl),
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
        children: <Widget>[
          Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: AppColors.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: ExcludeSemantics(
                child: CustomPaint(
                  size: const Size.square(52),
                  painter: const _TomatoLeafLinePainter(),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            l10n.historyEmptyTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.h2,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            l10n.historyEmptyBody,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.inkMuted),
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onGoToScan,
              icon: const Icon(Icons.center_focus_weak_rounded),
              label: Text(l10n.historyGoToScanButton),
            ),
          ),
        ],
      ),
    );
  }
}

class _TomatoLeafLinePainter extends CustomPainter {
  const _TomatoLeafLinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    final Paint stroke = Paint()
      ..color = AppColors.onPrimary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Compound tomato leaf outline with paired leaflets and central midrib.
    final Path leafOutline = Path()
      ..moveTo(w * 0.50, h * 0.14)
      ..quadraticBezierTo(w * 0.72, h * 0.24, w * 0.68, h * 0.42)
      ..quadraticBezierTo(w * 0.86, h * 0.48, w * 0.80, h * 0.64)
      ..quadraticBezierTo(w * 0.72, h * 0.78, w * 0.50, h * 0.80)
      ..quadraticBezierTo(w * 0.28, h * 0.78, w * 0.20, h * 0.64)
      ..quadraticBezierTo(w * 0.14, h * 0.48, w * 0.32, h * 0.42)
      ..quadraticBezierTo(w * 0.28, h * 0.24, w * 0.50, h * 0.14)
      ..close();
    canvas.drawPath(leafOutline, stroke);

    // Stem and central midrib.
    canvas.drawLine(
      Offset(w * 0.50, h * 0.26),
      Offset(w * 0.50, h * 0.90),
      stroke,
    );
    // Lateral tomato leaf veins.
    canvas.drawLine(
      Offset(w * 0.50, h * 0.44),
      Offset(w * 0.36, h * 0.36),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.44),
      Offset(w * 0.64, h * 0.36),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.62),
      Offset(w * 0.30, h * 0.56),
      stroke,
    );
    canvas.drawLine(
      Offset(w * 0.50, h * 0.62),
      Offset(w * 0.70, h * 0.56),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _TomatoLeafLinePainter oldDelegate) => false;
}
