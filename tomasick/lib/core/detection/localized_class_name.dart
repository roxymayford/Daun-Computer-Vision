import '../../app/l10n/app_localizations.dart';

/// Maps a canonical model `class_id` to its localized Indonesian UI label
/// (`ML-INTEGRATION` §5).
String localizedClassName(AppLocalizations l10n, String classId) {
  return switch (classId) {
    'bacterial_spot' => l10n.classBacterialSpot,
    'early_blight' => l10n.classEarlyBlight,
    'healthy' => l10n.classHealthy,
    'late_blight' => l10n.classLateBlight,
    'leaf_mold' => l10n.classLeafMold,
    'mosaic_virus' => l10n.classMosaicVirus,
    'septoria_spot' => l10n.classSeptoriaSpot,
    'spotted_spider_mites' => l10n.classSpottedSpiderMites,
    'target_spot' => l10n.classTargetSpot,
    'yellow_leaf_curl' => l10n.classYellowLeafCurl,
    _ => classId,
  };
}
