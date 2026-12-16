import '../domain/user_preferences.dart';
import '../domain/user_preferences_store.dart';

/// Keeps preferences for the life of the app run only (the test default).
class InMemoryUserPreferencesStore implements UserPreferencesStore {
  InMemoryUserPreferencesStore([UserPreferences? initial])
      : _value = initial ?? const UserPreferences();

  UserPreferences _value;

  @override
  UserPreferences load() => _value;

  @override
  Future<void> save(UserPreferences preferences) async {
    _value = preferences;
  }
}
