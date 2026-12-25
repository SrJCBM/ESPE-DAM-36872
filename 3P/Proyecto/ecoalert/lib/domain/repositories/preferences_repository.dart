abstract interface class PreferencesRepository {
  bool get onboardingDone;
  Future<void> completeOnboarding();

  bool get notificationsEnabled;
  Future<void> setNotificationsEnabled(bool value);

  String get lastEmail;
  Future<void> setLastEmail(String value);
}
