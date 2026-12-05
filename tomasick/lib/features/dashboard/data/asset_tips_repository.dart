import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../core/errors/failure.dart';
import '../../../core/errors/result.dart';
import '../../../core/logging/app_logger.dart';
import '../domain/daily_tip.dart';
import '../domain/tips_repository.dart';

/// [TipsRepository] backed by bundled `assets/data/tips.json` (`FR-28`).
class AssetTipsRepository implements TipsRepository {
  /// Creates an [AssetTipsRepository].
  AssetTipsRepository({
    AssetBundle? assetBundle,
    this.assetPath = defaultAssetPath,
  }) : _assetBundle = assetBundle ?? rootBundle;

  /// Default bundled asset path.
  static const String defaultAssetPath = 'assets/data/tips.json';

  static final Logger _log = AppLogger.scope('dashboard.tips');

  final AssetBundle _assetBundle;

  /// Asset path loaded by [getAll].
  final String assetPath;

  List<DailyTip>? _cachedTips;

  @override
  Future<Result<List<DailyTip>, Failure>> getAll() async {
    try {
      final List<DailyTip>? cached = _cachedTips;
      if (cached != null) {
        return Success<List<DailyTip>, Failure>(cached);
      }

      final String rawJson = await _assetBundle.loadString(
        assetPath,
        cache: false,
      );
      final List<DailyTip> parsed = parseTipsJson(rawJson);
      _cachedTips = parsed;
      return Success<List<DailyTip>, Failure>(parsed);
    } catch (error) {
      _log.severe('Failed to load daily tips from $assetPath', error);
      return Err<List<DailyTip>, Failure>(
        StorageFailure('Tips harian gagal dimuat dari aset aplikasi.', error),
      );
    }
  }

  /// Parses [rawJson] into an immutable list of [DailyTip] entries.
  static List<DailyTip> parseTipsJson(String rawJson) {
    final Object? decoded = jsonDecode(rawJson);
    if (decoded is! List || decoded.isEmpty) {
      throw const FormatException('tips.json must be a non-empty JSON array.');
    }

    final List<DailyTip> result = <DailyTip>[];
    final Set<String> seenIds = <String>{};
    for (final Object? item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Each tip entry must be a JSON object.');
      }
      final String id = _requireString(item, 'id');
      if (!seenIds.add(id)) {
        throw FormatException('Duplicate tip id: $id');
      }
      final String categoryRaw = _requireString(item, 'category');
      final TipCategory category = switch (categoryRaw) {
        'photo' => TipCategory.photo,
        'care' => TipCategory.care,
        _ => throw FormatException('Invalid tip category: $categoryRaw'),
      };
      final String text = _requireString(item, 'text');
      result.add(DailyTip(id: id, category: category, text: text));
    }
    return List<DailyTip>.unmodifiable(result);
  }

  static String _requireString(Map<String, dynamic> map, String key) {
    final Object? value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw FormatException('Missing or empty string field: $key');
    }
    return value.trim();
  }
}

/// Provides the offline [TipsRepository] (`FR-28`).
final tipsRepositoryProvider = Provider<TipsRepository>(
  (Ref ref) => AssetTipsRepository(),
);
