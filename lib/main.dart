import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/providers/http_client_provider.dart';
import 'core/storage/saved_data_reset.dart';
import 'features/catalog/data/open_library_book_repository.dart';
import 'features/catalog/data/shared_prefs_study_note_repository.dart';
import 'features/catalog/presentation/catalog_provider.dart';
import 'features/catalog/presentation/study_notes_provider.dart';
import 'features/reservations/data/shared_prefs_reservation_repository.dart';
import 'features/reservations/data/shared_prefs_user_preferences_store.dart';
import 'features/reservations/presentation/preferences_provider.dart';
import 'features/reservations/presentation/reservations_provider.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Open the preference store once, before the first frame, so the
  // repositories below can read synchronously from its in-memory cache.
  final prefs = await SharedPreferences.getInstance();
  final reservations = SharedPrefsReservationRepository(prefs);
  final studyNotes = SharedPrefsStudyNoteRepository(prefs);

  runApp(
    ProviderScope(
      overrides: [
        // The providers default to in-memory versions (which is what tests
        // want). The real app swaps in the persistent ones here.
        reservationRepositoryProvider.overrideWithValue(reservations),
        studyNoteRepositoryProvider.overrideWithValue(studyNotes),
        userPreferencesStoreProvider.overrideWithValue(
          SharedPrefsUserPreferencesStore(prefs),
        ),
        bookRepositoryProvider.overrideWith(
          (ref) => OpenLibraryBookRepository(
            client: ref.watch(httpClientProvider),
            userAgent: 'LibSpace/1.0 (contact: leawitad@gmail.com)',
          ),
        ),
        // Lets the error states offer "Reset" for unreadable saved data.
        resetSavedReservationsProvider.overrideWithValue(reservations.clear),
        resetSavedStudyNotesProvider.overrideWithValue(studyNotes.clear),
      ],
      child: const App(),
    ),
  );
}
