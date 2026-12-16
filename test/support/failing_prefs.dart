import 'package:shared_preferences/shared_preferences.dart';

/// Preferences whose writes always fail (`setString` and `remove` return
/// `false`), like a full disk. Reads find nothing stored.
class WriteFailingPreferences implements SharedPreferences {
  @override
  String? getString(String key) => null;

  @override
  Future<bool> setString(String key, String value) async => false;

  @override
  Future<bool> remove(String key) async => false;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw UnimplementedError('${invocation.memberName} is not faked');
  }
}
