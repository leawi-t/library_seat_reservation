import 'package:flutter/material.dart';

import '../storage/saved_data_reset.dart';

/// Asks the student to confirm, then runs [reset].
///
/// Returns `true` only when the data was actually wiped. If the wipe itself
/// fails, a snackbar says so and `false` is returned.
Future<bool> confirmAndReset(
  BuildContext context, {
  required String title,
  required String message,
  required SavedDataReset reset,
}) async {
  // Captured before the awaits below.
  final messenger = ScaffoldMessenger.of(context);

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text('Reset'),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;

  try {
    await reset();
    return true;
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Could not reset saved data. Try again.')),
    );
    return false;
  }
}
