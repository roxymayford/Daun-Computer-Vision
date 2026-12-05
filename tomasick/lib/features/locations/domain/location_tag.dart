/// User-defined garden bed or plant location tag (`DATA-MODEL.md` §1.4, `FR-29`).
class LocationTag {
  /// Creates a [LocationTag].
  const LocationTag({
    required this.id,
    required this.name,
    required this.createdAt,
  });

  /// Database primary key.
  final int id;

  /// Unique display name (1..40 chars, e.g. "Bedeng A").
  final String name;

  /// Creation timestamp in UTC.
  final DateTime createdAt;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is LocationTag &&
        other.id == id &&
        other.name == name &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode => Object.hash(id, name, createdAt);
}
