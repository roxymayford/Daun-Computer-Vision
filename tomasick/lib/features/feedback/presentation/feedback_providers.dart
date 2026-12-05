import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/drift_feedback_repository.dart';
import '../domain/feedback_entry.dart';

/// Watches user correction feedback for one persisted scan (`SCR-04`, `SCR-06a`, `SCR-07`).
final feedbackForScanProvider = StreamProvider.autoDispose
    .family<FeedbackEntry?, int>((Ref ref, int scanId) {
      return ref.watch(feedbackRepositoryProvider).watchFeedbackForScan(scanId);
    });

/// Watches total number of corrected scans available for export (`SCR-10`).
final feedbackCountProvider = StreamProvider.autoDispose<int>((Ref ref) {
  return ref.watch(feedbackRepositoryProvider).watchFeedbackCount();
});
