import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

/// Application logger backed by `package:logging` (ARCHITECTURE §8).
///
/// Logs strictly to local device output; nothing is ever sent over a network.
class AppLogger {
  AppLogger._();

  static bool _initialized = false;

  /// Root logger for the tomasick app.
  static final Logger root = Logger('tomasick');

  /// Initializes root log level and local listener once.
  static void init() {
    if (_initialized) return;
    _initialized = true;
    Logger.root.level = kReleaseMode ? Level.INFO : Level.FINE;
    Logger.root.onRecord.listen((record) {
      developer.log(
        record.message,
        time: record.time,
        level: record.level.value,
        name: record.loggerName,
        error: record.error,
        stackTrace: record.stackTrace,
      );
    });
  }

  /// Returns a scoped logger beneath `tomasick`.
  static Logger scope(String name) {
    init();
    return Logger('tomasick.$name');
  }
}
