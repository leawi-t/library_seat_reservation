import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/core/theme/app_theme.dart';
import 'package:library_seat_reservation/features/reservations/data/shared_prefs_user_preferences_store.dart';
import 'package:library_seat_reservation/features/reservations/domain/user_preferences.dart';
import 'package:library_seat_reservation/features/reservations/presentation/preferences_provider.dart';
import 'package:library_seat_reservation/features/reservations/presentation/widgets/reservation_preferences_section.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/failing_prefs.dart';
import '../../support/prefs_support.dart';

/// Preferences (AI consent, reminder lead time) survive an app restart.
void main() {
  ProviderContainer appRun(SharedPreferences prefs) {
    return ProviderContainer(
      overrides: [
        userPreferencesStoreProvider.overrideWithValue(
          SharedPrefsUserPreferencesStore(prefs),
        ),
      ],
    );
  }

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('choices made in one run are the starting values of the next', () async {
    final firstRun = appRun(prefs);
    firstRun.read(userPreferencesProvider.notifier)
      ..setAiConsent(true)
      ..setReminderLeadMinutes(30);
    await pumpEventQueue(); // let the background save finish
    firstRun.dispose();

    final secondRun = appRun(await simulateRestart(prefs));
    addTearDown(secondRun.dispose);

    expect(
      secondRun.read(userPreferencesProvider),
      const UserPreferences(hasGrantedAiConsent: true, reminderLeadMinutes: 30),
    );
  });

  test('a failed save does not break the choice for this run', () async {
    final container = ProviderContainer(
      overrides: [
        userPreferencesStoreProvider.overrideWithValue(
          SharedPrefsUserPreferencesStore(WriteFailingPreferences()),
        ),
      ],
    );
    addTearDown(container.dispose);

    container.read(userPreferencesProvider.notifier).setAiConsent(true);
    await pumpEventQueue();

    expect(container.read(userPreferencesProvider).hasGrantedAiConsent, isTrue);
  });

  testWidgets(
    'the preferences section shows the saved choices after a restart',
    (tester) async {
      await SharedPrefsUserPreferencesStore(prefs).save(
        const UserPreferences(
          hasGrantedAiConsent: true,
          reminderLeadMinutes: 30,
        ),
      );
      final afterRestart = await simulateRestart(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userPreferencesStoreProvider.overrideWithValue(
              SharedPrefsUserPreferencesStore(afterRestart),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: ReservationPreferencesSection()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      expect(find.text('30 min'), findsOneWidget);
    },
  );
}
