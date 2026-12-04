import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_config.dart';
import 'app_config_loader.dart';

/// Provides the asset loader for [AppConfig].
final appConfigLoaderProvider = Provider<AppConfigLoader>(
  (ref) => const AppConfigLoader(),
);

/// Loads and caches [AppConfig] from `assets/config/app_config.json`.
final appConfigProvider = FutureProvider<AppConfig>(
  (ref) => ref.watch(appConfigLoaderProvider).load(),
);
