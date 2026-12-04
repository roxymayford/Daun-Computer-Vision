import 'package:material_ui/material_ui.dart';

import '../../../../app/l10n/app_localizations.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/detection/detection.dart';
import '../../../../core/detection/detector_repository.dart';
import '../../../../core/detection/live_detection.dart';
import '../../../scan/presentation/widgets/detection_box_overlay.dart';

/// Renders an upright still image with all bounding boxes `>= tierUncertainMin`
/// overlaid accurately in original image aspect ratio (`FR-07`, `TC-08`).
class StillDetectionImage extends StatelessWidget {
  /// Creates a [StillDetectionImage].
  const StillDetectionImage({
    super.key,
    required this.output,
    required this.config,
  });

  /// Normalized still image and parsed detections.
  final StillDetectionOutput output;

  /// Active threshold configuration (`tierConfidentMin`, `tierUncertainMin`).
  final AppConfig config;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final double aspectRatio = output.imageWidth > 0 && output.imageHeight > 0
        ? output.imageWidth / output.imageHeight
        : 1.0;

    final List<LiveDetection> overlayDetections = output.detections
        .map(
          (Detection d) => LiveDetection(
            classId: d.classId,
            score: d.score,
            box: d.normalizedBox,
          ),
        )
        .toList(growable: false);

    return Semantics(
      label: l10n.resultBoxesSemantic(overlayDetections.length),
      image: true,
      child: Center(
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Image.memory(
                output.imageBytes,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
              DetectionBoxOverlay(
                detections: overlayDetections,
                config: config,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
