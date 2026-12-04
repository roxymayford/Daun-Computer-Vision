/// Severity tier of a tomato leaf condition (`DATA-MODEL.md` §4).
enum DiseaseSeverity {
  /// Healthy leaf (`tidak_ada`).
  none,

  /// Low severity (`rendah`).
  low,

  /// Medium severity (`sedang`).
  medium,

  /// High severity (`tinggi`).
  high,
}

/// Citation entry for offline disease knowledge (`DATA-MODEL.md` §4).
class DiseaseSource {
  /// Creates a [DiseaseSource].
  const DiseaseSource({required this.title, required this.url});

  /// Reference publication or extension title.
  final String title;

  /// Reference URL displayed as plain offline attribution text.
  final String url;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DiseaseSource && other.title == title && other.url == url;
  }

  @override
  int get hashCode => Object.hash(title, url);
}

/// Structured offline guidance for one tomato leaf class (`FR-12`, `FR-13`).
class DiseaseInfo {
  /// Creates a [DiseaseInfo].
  const DiseaseInfo({
    required this.classId,
    required this.nameId,
    required this.nameCommon,
    required this.pathogen,
    required this.severity,
    required this.symptoms,
    required this.cause,
    required this.treatment,
    required this.prevention,
    required this.seeExpertWhen,
    required this.sources,
    required this.expertVerified,
  });

  /// Canonical class ID matching `labels.txt`.
  final String classId;

  /// Indonesian disease/condition name.
  final String nameId;

  /// Common English / scientific name.
  final String nameCommon;

  /// Causal organism or absence of pathogen.
  final String pathogen;

  /// Qualitative severity tier.
  final DiseaseSeverity severity;

  /// Observable leaf symptoms.
  final List<String> symptoms;

  /// Short cause and spread summary.
  final String cause;

  /// Recommended non-branded handling steps.
  final List<String> treatment;

  /// Preventive cultivation practices.
  final List<String> prevention;

  /// Escalation guidance to contact agricultural extension workers.
  final String seeExpertWhen;

  /// Public reference sources (`>= 1`).
  final List<DiseaseSource> sources;

  /// Whether an external agronomist reviewed the copy (`false` for MVP).
  final bool expertVerified;
}

/// Parsed offline disease catalog (`assets/data/diseases.json`).
class DiseaseCatalog {
  /// Creates a [DiseaseCatalog].
  const DiseaseCatalog({
    required this.schemaVersion,
    required this.contentVersion,
    required this.diseases,
  });

  /// Schema version (`1`).
  final int schemaVersion;

  /// Content version date string.
  final String contentVersion;

  /// Ordered list of disease entries.
  final List<DiseaseInfo> diseases;
}
