/// Persists and reads whether first-run onboarding has been completed (`FR-14`).
abstract class OnboardingRepository {
  /// Returns `true` when the user has completed `SCR-01`.
  bool isOnboardingDone();

  /// Updates the persisted onboarding completion flag to [done].
  Future<void> setOnboardingDone(bool done);
}
