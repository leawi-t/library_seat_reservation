import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_user_preferences_store.dart';
import 'package:library_seat_reservation/features/reservations/domain/user_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/failing_prefs.dart';
import '../../../support/prefs_support.dart';

void main() {
  late SharedPreferences prefs;

  Future<void> startWith(Map<String, Object> stored) async {
    SharedPreferences.setMockInitialValues(stored);
    prefs = await SharedPreferences.getInstance();
  }

  setUp(() => startWith({}));

  test('first launch: the defaults', () {
    expect(
      SharedPrefsUserPreferencesStore(prefs).load(),
      const UserPreferences(),
    );
  });

  test('saved preferences are loaded back', () async {
    final store = SharedPrefsUserPreferencesStore(prefs);
    const chosen = UserPreferences(
      hasGrantedAiConsent: true,
      reminderLeadMinutes: 30,
    );

    await store.save(chosen);

    expect(store.load(), chosen);
  });

  test('preferences are still there after the app restarts', () async {
    const chosen = UserPreferences(
      hasGrantedAiConsent: true,
      reminderLeadMinutes: 15,
    );
    await SharedPrefsUserPreferencesStore(prefs).save(chosen);

    final afterRestart = await simulateRestart(prefs);

    expect(SharedPrefsUserPreferencesStore(afterRestart).load(), chosen);
  });

  group('unreadable data falls back to the defaults', () {
    const key = SharedPrefsUserPreferencesStore.storageKey;

    test('text that is not JSON', () async {
      await startWith({key: '{broken'});
      expect(
        SharedPrefsUserPreferencesStore(prefs).load(),
        const UserPreferences(),
      );
    });

    test('an unknown version', () async {
      await startWith({key: '{"version": 99, "hasGrantedAiConsent": true}'});
      expect(
        SharedPrefsUserPreferencesStore(prefs).load(),
        const UserPreferences(),
      );
    });

    test('a lead time the dropdown does not offer', () async {
      await startWith({
        key:
            '{"version": 1, "hasGrantedAiConsent": true, '
            '"reminderLeadMinutes": 7}',
      });
      final loaded = SharedPrefsUserPreferencesStore(prefs).load();

      // The valid field is kept; only the bad one is replaced.
      expect(loaded.hasGrantedAiConsent, isTrue);
      expect(
        loaded.reminderLeadMinutes,
        const UserPreferences().reminderLeadMinutes,
      );
    });

    test('fields of the wrong type', () async {
      await startWith({
        key:
            '{"version": 1, "hasGrantedAiConsent": "yes", '
            '"reminderLeadMinutes": "10"}',
      });
      expect(
        SharedPrefsUserPreferencesStore(prefs).load(),
        const UserPreferences(),
      );
    });
  });

  test('a failed write is reported to the caller', () async {
    final store = SharedPrefsUserPreferencesStore(WriteFailingPreferences());

    expect(store.save(const UserPreferences()), throwsStateError);
  });
}
