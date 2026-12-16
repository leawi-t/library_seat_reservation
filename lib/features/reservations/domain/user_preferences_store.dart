import 'user_preferences.dart';

/// Where [UserPreferences] are kept between app runs.
///
/// Loading is synchronous because the preference store is opened before the
/// first frame, so the first build already shows the saved values.
abstract interface class UserPreferencesStore {
  /// Never throws: unreadable data falls back to the defaults, because a
  /// broken preference must not stop the student from using the app.
  UserPreferences load();

  /// Throws if the preferences could not be saved.
  Future<void> save(UserPreferences preferences);
}
