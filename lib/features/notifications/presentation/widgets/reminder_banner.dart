import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../reservations/presentation/preferences_provider.dart';
import '../../../reservations/presentation/reservations_provider.dart';

/// In-app fallback: shown on every tab during the reminder window, whether or
/// not the system notification could be delivered.
class ReminderBanner extends ConsumerWidget {
  const ReminderBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeReservationProvider);
    if (active == null || !active.reminderEnabled) {
      return const SizedBox.shrink();
    }
    final leadMinutes = ref.watch(
      userPreferencesProvider.select((prefs) => prefs.reminderLeadMinutes),
    );
    final remaining = ref.watch(reservationCountdownProvider).value?.remaining;
    if (remaining == null ||
        remaining <= Duration.zero ||
        remaining > Duration(minutes: leadMinutes)) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;
    final end = TimeOfDay.fromDateTime(active.endTime).format(context);

    return Semantics(
      liveRegion: true,
      container: true,
      child: Material(
        color: colors.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(Icons.alarm, color: colors.onTertiaryContainer),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Seat ${active.seatCode} ends at $end. Time to wrap up.',
                  style: TextStyle(color: colors.onTertiaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
