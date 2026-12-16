import 'package:shared_preferences/shared_preferences.dart';

/// Simulates closing and reopening the app.
///
/// Copies everything [before] has stored into a brand-new in-memory
/// platform store and returns a fresh [SharedPreferences] over it. Nothing
/// cached by the old instance or the old repositories survives, which is
/// what a cold start looks like.
Future<SharedPreferences> simulateRestart(SharedPreferences before) async {
  final stored = <String, Object>{
    for (final key in before.getKeys()) key: before.get(key)!,
  };
  SharedPreferences.setMockInitialValues(stored);
  return SharedPreferences.getInstance();
}
