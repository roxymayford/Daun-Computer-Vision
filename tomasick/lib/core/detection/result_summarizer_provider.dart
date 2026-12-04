import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import 'result_summarizer.dart';

/// Creates a [ResultSummarizer] configured from a loaded [AppConfig].
final resultSummarizerProvider = Provider.family<ResultSummarizer, AppConfig>((
  ref,
  AppConfig config,
) {
  return ConfigResultSummarizer(config);
});
