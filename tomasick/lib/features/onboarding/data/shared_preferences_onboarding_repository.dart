import 'package:shared_preferences/shared_preferences.dart';

import '../domain/onboarding_repository.dart';

/// `SharedPreferences`-backed [OnboardingRepository] (`DATA-MODEL.md` §1.4).
class SharedPreferencesOnboardingRepository implements OnboardingRepository {
  /// Creates a [SharedPreferencesOnboardingRepository] using [prefs].
  const SharedPreferencesOnboardingRepository(this._prefs);

  /// Preference key defined in `DATA-MODEL.md` §1.4.
  static const String onboardingDoneKey = 'onboarding_done';

  final SharedPreferences _prefs;

  @override
  bool isOnboardingDone() => _prefs.getBool(onboardingDoneKey) ?? false;

  @override
  Future<void> setOnboardingDone(bool done) async {
    await _prefs.setBool(onboardingDoneKey, done);
  }
}

/// Lightweight in-memory fallback [OnboardingRepository] for tests and defaults.
class InMemoryOnboardingRepository implements OnboardingRepository {
  /// Creates an [InMemoryOnboardingRepository] with [initialDone].
  InMemoryOnboardingRepository({bool initialDone = false})
    : _done = initialDone;

  bool _done;

  @override
  bool isOnboardingDone() => _done;

  @override
  Future<void> setOnboardingDone(bool done) async {
    _done = done;
  }
}
