import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Line-art compound tomato leaf inside a soft blush circle (`DESIGN.md` §2.3).
class TomatoLeafIllustration extends StatelessWidget {
  /// Creates a [TomatoLeafIllustration].
  const TomatoLeafIllustration({super.key, this.circleSize = 88});

  /// Diameter of the surrounding circular container.
  final double circleSize;

  @override
  Widget build(BuildContext context) {
    final double iconSize = circleSize * (52 / 88);
    return Container(
      width: circleSize,
      height: circleSize,
      decoration: const BoxDecoration(
        color: AppColors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: ExcludeSemantics(
          child: CustomPaint(
            size: Size.square(iconSize),
            painter: const _TomatoLeafLinePainter(),
          ),
        ),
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
      ..color = AppColors.onPrimaryContainer
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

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

    canvas.drawLine(
      Offset(w * 0.50, h * 0.26),
      Offset(w * 0.50, h * 0.90),
      stroke,
    );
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
