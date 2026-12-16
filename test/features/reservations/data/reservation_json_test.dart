import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/reservations/data/reservation_json.dart';
import 'package:library_seat_reservation/features/reservations/domain/reservation.dart';

void main() {
  final reservation = Reservation(
    id: 'res-1',
    userId: 'user-1',
    seatId: 'seat-b01',
    seatCode: 'B-01',
    startTime: DateTime(2026, 12, 16, 14),
    endTime: DateTime(2026, 12, 16, 16, 30),
    reminderEnabled: true,
    status: ReservationStatus.checkedIn,
  );

  /// A valid document with [change] applied to its first reservation.
  String documentWith(void Function(Map<String, dynamic> first) change) {
    final document =
        jsonDecode(ReservationJson.encode([reservation]))
            as Map<String, dynamic>;
    final first = (document['reservations'] as List).first
        as Map<String, dynamic>;
    change(first);
    return jsonEncode(document);
  }

  test('round-trips every field, including the status and both times', () {
    final decoded = ReservationJson.decode(ReservationJson.encode([reservation]));

    expect(decoded, [reservation]);
  });

  test('round-trips an empty list', () {
    expect(ReservationJson.decode(ReservationJson.encode(const [])), isEmpty);
  });

  test('stores the status by name and the times as ISO-8601 strings', () {
    final json = ReservationJson.toJson(reservation);

    expect(json['status'], 'checkedIn');
    expect(json['startTime'], '2026-12-16T14:00:00.000');
    expect(json['endTime'], '2026-12-16T16:30:00.000');
  });

  group('decode rejects data with the wrong shape', () {
    Matcher formatError([String? mentions]) => throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            mentions == null ? isNotEmpty : contains(mentions),
          ),
        );

    test('text that is not JSON', () {
      expect(() => ReservationJson.decode('not json'), formatError());
    });

    test('a JSON list instead of the versioned object', () {
      expect(() => ReservationJson.decode('[]'), formatError('object'));
    });

    test('an unknown version', () {
      expect(
        () => ReservationJson.decode('{"version": 99, "reservations": []}'),
        formatError('99'),
      );
    });

    test('reservations that are not a list', () {
      expect(
        () => ReservationJson.decode('{"version": 1, "reservations": {}}'),
        formatError('list'),
      );
    });

    test('an unknown status name', () {
      final source = documentWith((first) => first['status'] = 'on_fire');
      expect(() => ReservationJson.decode(source), formatError('on_fire'));
    });

    test('a missing field, naming the field', () {
      final source = documentWith((first) => first.remove('seatCode'));
      expect(() => ReservationJson.decode(source), formatError('seatCode'));
    });

    test('a field of the wrong type, naming the field', () {
      final source = documentWith((first) => first['reminderEnabled'] = 'yes');
      expect(
        () => ReservationJson.decode(source),
        formatError('reminderEnabled'),
      );
    });

    test('a time that is not a date', () {
      final source = documentWith((first) => first['endTime'] = 'yesterday');
      expect(() => ReservationJson.decode(source), formatError());
    });
  });
}
