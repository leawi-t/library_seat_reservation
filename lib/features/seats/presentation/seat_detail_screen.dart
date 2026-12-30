import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/status_message_view.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../../reservations/domain/booking_failure.dart';
import '../../reservations/presentation/preferences_provider.dart';
import '../domain/booking_draft.dart';
import '../domain/seat.dart';
import 'booking_draft_provider.dart';
import 'seats_provider.dart';
import 'widgets/seat_map_placeholder.dart';

class SeatDetailScreen extends ConsumerWidget {
  const SeatDetailScreen({required this.seatId, super.key});

  final String seatId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final seatAsync = ref.watch(seatDetailProvider(seatId));
    final loadedSeat = seatAsync.value;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Back to seats',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.seats),
        ),
        title: Text(loadedSeat == null ? 'Seat' : 'Seat ${loadedSeat.code}'),
      ),
      body: seatAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => StatusMessageView(
          icon: Icons.error_outline,
          message: 'Could not load this seat.',
          actionLabel: 'Retry',
          onAction: () => ref.invalidate(seatDetailProvider(seatId)),
        ),
        data: (seat) => seat == null
            ? StatusMessageView(
                icon: Icons.event_seat_outlined,
                message: 'Seat not found',
                actionLabel: 'Back to seats',
                onAction: () => context.go(AppRoutes.seats),
              )
            : _SeatBookingBody(seat: seat),
      ),
    );
  }
}

class _SeatBookingBody extends ConsumerStatefulWidget {
  const _SeatBookingBody({required this.seat});

  final Seat seat;

  @override
  ConsumerState<_SeatBookingBody> createState() => _SeatBookingBodyState();
}

class _SeatBookingBodyState extends ConsumerState<_SeatBookingBody> {
  /// True while the reservation is being saved, so a second tap cannot
  /// book twice and the student sees that something is happening.
  bool _submitting = false;

  Seat get seat => widget.seat;

  Future<void> _reserve() async {
    // Captured before the await: booking invalidates seat providers, so
    // this widget may be rebuilt before the call returns.
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final permission = ref.read(notificationPermissionProvider.notifier);
    final wantsReminder = ref.read(bookingDraftProvider).reminderEnabled;

    setState(() => _submitting = true);

    BookingFailure? failure;
    try {
      failure = await ref.read(bookingDraftProvider.notifier).submit(seat);
    } catch (_) {
      // Saving can fail (for example, storage is full). The notifier has
      // already released the seat, so the student can simply try again.
      if (mounted) setState(() => _submitting = false);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Could not save your reservation. Please try again.'),
        ),
      );
      return;
    }

    if (mounted) setState(() => _submitting = false);
    if (failure != null) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
      return;
    }
    router.go(AppRoutes.reservations);
    // Asked only once there is something to remind the student about.
    if (wantsReminder) unawaited(permission.request());
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final draft = ref.watch(bookingDraftProvider);
    final draftNotifier = ref.read(bookingDraftProvider.notifier);
    final leadMinutes = ref.watch(
      userPreferencesProvider.select((prefs) => prefs.reminderLeadMinutes),
    );
    final aiConsent = ref.watch(
      userPreferencesProvider.select((prefs) => prefs.hasGrantedAiConsent),
    );

    final start = TimeOfDay.fromDateTime(draft.startTime).format(context);
    final end = TimeOfDay.fromDateTime(draft.endTime).format(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        SeatMapPlaceholder(seat: seat),
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            Chip(label: Text(seat.floorArea)),
            if (seat.hasPowerOutlet)
              const Chip(
                avatar: Icon(Icons.power),
                label: Text('Power outlet'),
              ),
            if (seat.isQuietZone) const Chip(label: Text('Quiet zone')),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (!seat.isAvailable) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Icon(Icons.event_busy, color: colors.error),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      seat.reservedUntil != null
                          ? 'This seat is reserved until '
                                '${TimeOfDay.fromDateTime(seat.reservedUntil!).format(context)}.'
                          : 'This seat is currently reserved.',
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          const FilledButton(onPressed: null, child: Text('Seat unavailable')),
        ] else ...[
          Text('Duration', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: [
                for (final hours in BookingDraft.allowedDurationHours)
                  ButtonSegment<int>(
                    value: hours,
                    label: Text(BookingDraft.durationLabel(hours)),
                  ),
              ],
              selected: {draft.durationHours},
              showSelectedIcon: false,
              onSelectionChanged: (selection) =>
                  draftNotifier.setDurationHours(selection.first),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Today · $start – $end', style: textTheme.titleMedium),
          Text(
            'Ends at $end · cancel any time',
            style: textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const Divider(height: AppSpacing.xl),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Remind me $leadMinutes min before it ends'),
            subtitle: const Text('Local notification · needs permission'),
            value: draft.reminderEnabled,
            onChanged: draftNotifier.setReminderEnabled,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Allow AI study summaries'),
            subtitle: const Text('Sends book info to Gemini · change anytime'),
            value: aiConsent,
            onChanged: ref.read(userPreferencesProvider.notifier).setAiConsent,
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: !_submitting ? _reserve : null,
            child: _submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      semanticsLabel: 'Reserving seat',
                    ),
                  )
                : Text('Reserve seat ${seat.code}'),
          ),
        ],
      ],
    );
  }
}
