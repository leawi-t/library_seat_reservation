import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/core/providers/clock_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/domain/seat.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';

void main() {
  test('seatsProvider refreshes automatically at nearest expiry', () async {
    var now = DateTime.utc(2026, 12, 30, 12);
    final expiry = now.add(const Duration(milliseconds: 100));
    final repository = InMemorySeatRepository(
      clock: () => now,
      initialSeats: [
        Seat(
          id: 'seat_a101',
          code: 'A-101',
          floorArea: '1st Floor',
          hasPowerOutlet: true,
          isQuietZone: false,
          isAvailable: false,
          reservedUntil: expiry,
        ),
      ],
    );

    final container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        seatRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);

    // Keep provider alive so timer invalidation triggers a reload.
    final subscription = container.listen(seatsProvider, (_, _) {});
    addTearDown(subscription.close);

    final initial = await container.read(seatsProvider.future);
    expect(initial.single.isAvailable, isFalse);

    // Advance the clock and wait past the scheduled refresh delay.
    now = expiry.add(const Duration(milliseconds: 10));
    await Future<void>.delayed(const Duration(milliseconds: 250));

    final refreshed = await container.read(seatsProvider.future);
    expect(refreshed.single.isAvailable, isTrue);
  });
}
