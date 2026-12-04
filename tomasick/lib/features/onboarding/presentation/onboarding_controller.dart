import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/shared_preferences_onboarding_repository.dart';
import '../domain/onboarding_repository.dart';

/// Provides the persistence layer for the `onboarding_done` flag (`FR-14`).
final onboardingRepositoryProvider = Provider<OnboardingRepository>(
  (ref) => InMemoryOnboardingRepository(),
);

/// Manages reactive completion state for first-run onboarding (`SCR-01`).
class OnboardingController extends Notifier<bool> {
  @override
  bool build() => ref.watch(onboardingRepositoryProvider).isOnboardingDone();

  /// Persists `onboarding_done = true` and notifies router guards.
  Future<void> completeOnboarding() async {
    await ref.read(onboardingRepositoryProvider).setOnboardingDone(true);
    state = true;
  }
}

/// Exposes whether onboarding (`SCR-01`) has been completed.
final onboardingControllerProvider =
    NotifierProvider<OnboardingController, bool>(OnboardingController.new);
