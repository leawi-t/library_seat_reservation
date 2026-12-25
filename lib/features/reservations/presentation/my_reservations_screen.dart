import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/saved_data_reset.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/confirm_and_reset.dart';
import '../../../core/widgets/status_message_view.dart';
import '../../auth/presentation/widgets/auth_account_section.dart';
import '../../catalog/presentation/widgets/saved_study_notes_section.dart';
import 'reservations_provider.dart';
import 'widgets/active_reservation_card.dart';
import 'widgets/no_active_reservation_card.dart';
import 'widgets/reservation_preferences_section.dart';

class MyReservationsScreen extends ConsumerWidget {
  const MyReservationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reservations = ref.watch(myReservationsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My reservations')),
      body: reservations.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) {
          // Only offered when the app can actually wipe the saved data.
          final reset = ref.read(resetSavedReservationsProvider);
          return StatusMessageView(
            icon: Icons.error_outline,
            message: 'Could not load your reservations.',
            actionLabel: 'Retry',
            onAction: () => ref.invalidate(myReservationsProvider),
            secondaryActionLabel: reset == null
                ? null
                : 'Reset saved reservations',
            onSecondaryAction: reset == null
                ? null
                : () async {
                    final done = await confirmAndReset(
                      context,
                      title: 'Reset saved reservations?',
                      message:
                          'Reservations saved on this device cannot be '
                          'read. Resetting deletes them, and this cannot be '
                          'undone.',
                      reset: reset,
                    );
                    if (done && context.mounted) {
                      ref.invalidate(myReservationsProvider);
                    }
                  },
          );
        },
        data: (_) => const _ReservationsContent(),
      ),
    );
  }
}

class _ReservationsContent extends ConsumerWidget {
  const _ReservationsContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeReservationProvider);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (active == null)
          const NoActiveReservationCard()
        else
          ActiveReservationCard(reservation: active),
        const SizedBox(height: AppSpacing.lg),
        const SavedStudyNotesSection(),
        const SizedBox(height: AppSpacing.lg),
        const ReservationPreferencesSection(),
        const SizedBox(height: AppSpacing.lg),
        const AuthAccountSection(),
      ],
    );
  }
}
