import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/in_memory_user_preferences_store.dart';
import '../domain/user_preferences.dart';
import '../domain/user_preferences_store.dart';

/// Where preferences are kept. In-memory by default (tests); `main.dart`
/// swaps in the `shared_preferences` store so they survive a restart.
final userPreferencesStoreProvider = Provider<UserPreferencesStore>((ref) {
  return InMemoryUserPreferencesStore();
});

final userPreferencesProvider =
    NotifierProvider<UserPreferencesNotifier, UserPreferences>(
      UserPreferencesNotifier.new,
    );

class UserPreferencesNotifier extends Notifier<UserPreferences> {
  @override
  UserPreferences build() => ref.read(userPreferencesStoreProvider).load();

  void setAiConsent(bool granted) {
    state = state.copyWith(hasGrantedAiConsent: granted);
    _persist();
  }

  void setReminderLeadMinutes(int minutes) {
    state = state.copyWith(reminderLeadMinutes: minutes);
    _persist();
  }

  /// Saves in the background. If saving fails the choice still applies for
  /// this app run; it is only lost on the next restart.
  void _persist() {
    final saving = ref.read(userPreferencesStoreProvider).save(state);
    unawaited(saving.then<void>((_) {}, onError: (Object _) {}));
  }
}
