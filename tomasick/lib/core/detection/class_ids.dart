/// Canonical class IDs ordered identically to `assets/models/labels.txt`
/// and `best.tflite` embedded metadata (`ML-INTEGRATION` §5).
const List<String> canonicalClassIds = <String>[
  'bacterial_spot',
  'early_blight',
  'healthy',
  'late_blight',
  'leaf_mold',
  'mosaic_virus',
  'septoria_spot',
  'spotted_spider_mites',
  'target_spot',
  'yellow_leaf_curl',
];

/// Class ID representing a healthy tomato leaf.
const String healthyClassId = 'healthy';

/// Returns `true` when [classId] represents the healthy leaf class.
bool isHealthyClass(String classId) => classId == healthyClassId;

/// Resolves a model class index to its canonical `class_id`, or `null` if out
/// of range.
String? classIdFromIndex(int index) {
  if (index < 0 || index >= canonicalClassIds.length) return null;
  return canonicalClassIds[index];
}
