import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/providers/http_client_provider.dart';
import 'core/storage/saved_data_reset.dart';
import 'features/catalog/data/gemini_ai_study_service.dart';
import 'features/catalog/data/in_memory_book_repository.dart';
import 'features/catalog/data/in_memory_campus_holdings.dart';
import 'features/catalog/data/open_library_book_repository.dart';
import 'features/catalog/data/shared_prefs_study_note_repository.dart';
import 'features/catalog/presentation/ai_study_provider.dart';
import 'features/catalog/presentation/catalog_provider.dart';
import 'features/catalog/presentation/study_notes_provider.dart';
import 'features/notifications/data/local_notification_service.dart';
import 'features/notifications/presentation/notification_providers.dart';
import 'features/reservations/data/shared_prefs_reservation_repository.dart';
import 'features/reservations/data/shared_prefs_user_preferences_store.dart';
import 'features/reservations/presentation/preferences_provider.dart';
import 'features/reservations/presentation/reservations_provider.dart';
import 'features/scanner/data/device_scanner_service.dart';
import 'features/scanner/presentation/scanner_provider.dart';
import 'features/scanner/presentation/widgets/camera_preview.dart';
import 'firebase_options.dart';

enum AppFlavor { dev, prod }

Future<void> bootstrap({required AppFlavor flavor}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final firebaseOptions =
      flavor == AppFlavor.dev &&
          !kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android
      ? DefaultFirebaseOptions.androidDev
      : DefaultFirebaseOptions.currentPlatform;

  await Firebase.initializeApp(options: firebaseOptions);

  // Firebase AI Logic rejects requests without an App Check token. The dev
  // flavour uses the fake AI service, so only prod needs one.
  if (flavor == AppFlavor.prod) {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
    );
  }

  if (flavor == AppFlavor.dev) {
    final emulatorHost =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : 'localhost';

    await FirebaseAuth.instance.useAuthEmulator(emulatorHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(emulatorHost, 8080);
  }

  final campusHoldings = InMemoryCampusHoldings({
    // Existing operating systems holdings
    '9781119320913': 2,
    '9780133591620': 3,
    '9780134670959': 2,
    '9780596005658': 1,
    '9780672329463': 2,
    '9781593272203': 3,
    '9780134092669': 4,

    // Computer science and software engineering
    '9780132350884': 2,
    '9780135957059': 2,
    '9781718502703': 4,
    '9781593279509': 2,

    // Algorithms, networking and data systems
    '9780262046305': 3,
    '9780136681557': 3,
    '9781449373320': 2,

    // Mathematics
    '9781259676512': 4,
    '9781285741550': 3,

    // Natural sciences
    '9780134414232': 2,
    '9780135188743': 3,
    '9780553380163': 2,

    // Business and economics
    '9780357722718': 4,
    '9780134725987': 2,
    '9780133856460': 2,

    // Psychology
    '9781319015893': 3,
    '9780374533557': 2,

    // African literature and history
    '9780385474542': 3,
    '9780316548182': 1,
  });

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

        // Use the device camera scanner and live camera preview.
        scannerServiceProvider.overrideWithValue(DeviceScannerService()),
        cameraPreviewBuilderProvider.overrideWithValue(
          (mode, onCode) => CameraPreview(mode: mode, onCode: onCode),
        ),

        if (flavor == AppFlavor.dev)
          bookRepositoryProvider.overrideWithValue(InMemoryBookRepository())
        else
          bookRepositoryProvider.overrideWith(
            (ref) => OpenLibraryBookRepository(
              client: ref.watch(httpClientProvider),
              userAgent: 'LibSpace/1.0 (contact: leawitad@gmail.com)',
              holdings: campusHoldings,
            ),
          ),
        notificationServiceProvider.overrideWithValue(
          LocalNotificationService(),
        ),
        if (flavor == AppFlavor.prod)
          aiStudyServiceProvider.overrideWith(
            (ref) => GeminiAiStudyService.firebase(),
          ),
        // Lets the error states offer "Reset" for unreadable saved data.
        resetSavedReservationsProvider.overrideWithValue(reservations.clear),
        resetSavedStudyNotesProvider.overrideWithValue(studyNotes.clear),
      ],
      child: const App(),
    ),
  );
}
