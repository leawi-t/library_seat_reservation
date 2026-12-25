import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/user_preferences.dart';
import '../domain/user_preferences_store.dart';

/// Keeps [UserPreferences] in `shared_preferences` as
/// `{"version": 1, "hasGrantedAiConsent": ..., "reminderLeadMinutes": ...}`.
class SharedPrefsUserPreferencesStore implements UserPreferencesStore {
  SharedPrefsUserPreferencesStore(this._prefs);

  final SharedPreferences _prefs;

  static const String storageKey = 'user_preferences.v1';
  static const int _version = 1;

  @override
  UserPreferences load() {
    const defaults = UserPreferences();
    final source = _prefs.getString(storageKey);
    if (source == null) return defaults;

    try {
      final decoded = jsonDecode(source);
      if (decoded is! Map<String, dynamic> || decoded['version'] != _version) {
        return defaults;
      }
      final consent = decoded['hasGrantedAiConsent'];
      final lead = decoded['reminderLeadMinutes'];
      return UserPreferences(
        hasGrantedAiConsent: consent is bool
            ? consent
            : defaults.hasGrantedAiConsent,
        // The dropdown only offers these values; anything else would crash it.
        reminderLeadMinutes:
            lead is int && UserPreferences.reminderLeadOptions.contains(lead)
            ? lead
            : defaults.reminderLeadMinutes,
      );
    } on FormatException {
      return defaults;
    }
  }

  @override
  Future<void> save(UserPreferences preferences) async {
    final saved = await _prefs.setString(
      storageKey,
      jsonEncode({
        'version': _version,
        'hasGrantedAiConsent': preferences.hasGrantedAiConsent,
        'reminderLeadMinutes': preferences.reminderLeadMinutes,
      }),
    );
    if (!saved) throw StateError('Could not save preferences.');
  }
}
