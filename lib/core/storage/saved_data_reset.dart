import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Wipes one kind of saved data from this device.
typedef SavedDataReset = Future<void> Function();

/// How the UI deletes saved reservations that can no longer be read.
///
/// `null` (the default, and what tests get) means "no reset offered". The
/// real app supplies one in `main.dart`.
final resetSavedReservationsProvider = Provider<SavedDataReset?>((ref) => null);

/// Same as [resetSavedReservationsProvider], for saved study notes.
final resetSavedStudyNotesProvider = Provider<SavedDataReset?>((ref) => null);
