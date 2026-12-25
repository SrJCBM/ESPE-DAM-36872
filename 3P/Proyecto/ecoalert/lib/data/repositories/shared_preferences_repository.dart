import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/preferences_repository.dart';

class SharedPreferencesRepository implements PreferencesRepository {
  const SharedPreferencesRepository(this._preferences);

  final SharedPreferences _preferences;

  @override
  bool get onboardingDone => _preferences.getBool('onboarding_done') ?? false;

  @override
  Future<void> completeOnboarding() =>
      _preferences.setBool('onboarding_done', true);

  @override
  bool get notificationsEnabled =>
      _preferences.getBool('notifications_enabled') ?? true;

  @override
  Future<void> setNotificationsEnabled(bool value) =>
      _preferences.setBool('notifications_enabled', value);

  @override
  String get lastEmail => _preferences.getString('last_email') ?? '';

  @override
  Future<void> setLastEmail(String value) =>
      _preferences.setString('last_email', value);
}
