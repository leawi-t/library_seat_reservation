import 'package:library_seat_reservation/features/reservations/domain/reservation.dart';

final now = DateTime(2026, 11, 26, 14);

/// A booking from 14:00 to 16:00.
Reservation booking({bool reminderEnabled = true}) => Reservation(
  id: 'res-1',
  userId: 'dummy-user-id',
  seatId: 'seat-b01',
  seatCode: 'B-01',
  startTime: now,
  endTime: DateTime(2026, 11, 26, 16),
  reminderEnabled: reminderEnabled,
  status: ReservationStatus.reserved,
);
