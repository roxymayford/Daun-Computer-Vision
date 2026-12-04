import 'dart:convert';

import 'disease_info.dart';

/// Parses and validates `assets/data/diseases.json` (`DATA-MODEL.md` §4, §6).
abstract final class DiseaseCatalogParser {
  /// Only schema version `1` is supported.
  static const int supportedSchemaVersion = 1;

  /// Parses [rawJson] into a [DiseaseCatalog], throwing [FormatException]
  /// if the schema version is unsupported or required fields are invalid.
  static DiseaseCatalog parse(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('diseases.json root must be a JSON object.');
    }

    final Object? schemaRaw = decoded['schema_version'];
    if (schemaRaw is! int || schemaRaw != supportedSchemaVersion) {
      throw FormatException(
        'Unsupported diseases.json schema_version: $schemaRaw',
      );
    }

    final String contentVersion = _requireNonEmptyString(
      decoded,
      'content_version',
    );
    final Object? rawDiseases = decoded['diseases'];
    if (rawDiseases is! List || rawDiseases.isEmpty) {
      throw const FormatException('diseases must be a non-empty JSON array.');
    }

    final Set<String> seenClassIds = <String>{};
    final List<DiseaseInfo> entries = <DiseaseInfo>[];
    for (final Object? item in rawDiseases) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException(
          'Each disease entry must be a JSON object.',
        );
      }
      final DiseaseInfo info = _parseEntry(item);
      if (!seenClassIds.add(info.classId)) {
        throw FormatException('Duplicate disease class_id: ${info.classId}');
      }
      entries.add(info);
    }

    return DiseaseCatalog(
      schemaVersion: schemaRaw,
      contentVersion: contentVersion,
      diseases: List<DiseaseInfo>.unmodifiable(entries),
    );
  }

  static DiseaseInfo _parseEntry(Map<String, dynamic> map) {
    final String classId = _requireNonEmptyString(map, 'class_id');
    final String nameId = _requireNonEmptyString(map, 'name_id');
    final String nameCommon = _requireNonEmptyString(map, 'name_common');
    final String pathogen = _requireNonEmptyString(map, 'pathogen');
    final DiseaseSeverity severity = _parseSeverity(
      _requireNonEmptyString(map, 'severity'),
    );
    final List<String> symptoms = _requireStringList(map, 'symptoms');
    final String cause = _requireNonEmptyString(map, 'cause');
    final List<String> treatment = _requireStringList(map, 'treatment');
    final List<String> prevention = _requireStringList(map, 'prevention');
    final String seeExpertWhen = _requireNonEmptyString(map, 'see_expert_when');
    final List<DiseaseSource> sources = _parseSources(map['sources']);
    final Object? expertVerifiedRaw = map['expert_verified'];
    if (expertVerifiedRaw is! bool) {
      throw const FormatException(
        'Missing or non-bool field: expert_verified.',
      );
    }

    return DiseaseInfo(
      classId: classId,
      nameId: nameId,
      nameCommon: nameCommon,
      pathogen: pathogen,
      severity: severity,
      symptoms: symptoms,
      cause: cause,
      treatment: treatment,
      prevention: prevention,
      seeExpertWhen: seeExpertWhen,
      sources: sources,
      expertVerified: expertVerifiedRaw,
    );
  }

  static DiseaseSeverity _parseSeverity(String raw) {
    return switch (raw) {
      'tidak_ada' => DiseaseSeverity.none,
      'rendah' => DiseaseSeverity.low,
      'sedang' => DiseaseSeverity.medium,
      'tinggi' => DiseaseSeverity.high,
      _ => throw FormatException('Invalid disease severity: $raw'),
    };
  }

  static List<DiseaseSource> _parseSources(Object? raw) {
    if (raw is! List || raw.isEmpty) {
      throw const FormatException(
        'sources must be a non-empty list with at least 1 reference.',
      );
    }
    final List<DiseaseSource> sources = <DiseaseSource>[];
    for (final Object? entry in raw) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Each source entry must be a JSON object.');
      }
      sources.add(
        DiseaseSource(
          title: _requireNonEmptyString(entry, 'title'),
          url: _requireNonEmptyString(entry, 'url'),
        ),
      );
    }
    return List<DiseaseSource>.unmodifiable(sources);
  }

  static String _requireNonEmptyString(Map<String, dynamic> map, String key) {
    final Object? value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Missing or empty string field: $key.');
    }
    return value.trim();
  }

  static List<String> _requireStringList(Map<String, dynamic> map, String key) {
    final Object? value = map[key];
    if (value is! List || value.isEmpty) {
      throw FormatException('Missing or empty string list field: $key.');
    }
    final List<String> result = <String>[];
    for (final Object? item in value) {
      if (item is! String || item.trim().isEmpty) {
        throw FormatException('Invalid list item in field: $key.');
      }
      result.add(item.trim());
    }
    return List<String>.unmodifiable(result);
  }
}
