import 'dart:convert';

import '../domain/reservation.dart';

/// Reads and writes reservations as a small versioned JSON document:
///
/// ```json
/// {"version": 1, "reservations": [ {...}, {...} ]}
/// ```
///
/// Written by hand (not generated) so the domain model stays untouched.
/// Dates are ISO-8601 strings and the status is stored by its *name*, so
/// reordering [ReservationStatus] later cannot silently change old data.
///
/// Anything that does not have the expected shape throws a
/// [FormatException] that says what is wrong.
abstract final class ReservationJson {
  static const int version = 1;

  static String encode(List<Reservation> reservations) {
    return jsonEncode({
      'version': version,
      'reservations': [for (final r in reservations) toJson(r)],
    });
  }

  static List<Reservation> decode(String source) {
    final decoded = jsonDecode(source); // throws FormatException if invalid
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Reservations must be a JSON object');
    }
    if (decoded['version'] != version) {
      throw FormatException(
        'Unknown reservations version: ${decoded['version']}',
      );
    }
    final items = decoded['reservations'];
    if (items is! List) {
      throw const FormatException('"reservations" must be a list');
    }
    return [
      for (final item in items)
        if (item is Map<String, dynamic>)
          fromJson(item)
        else
          throw const FormatException('Each reservation must be an object'),
    ];
  }

  static Map<String, dynamic> toJson(Reservation reservation) => {
        'id': reservation.id,
        'userId': reservation.userId,
        'seatId': reservation.seatId,
        'seatCode': reservation.seatCode,
        'startTime': reservation.startTime.toIso8601String(),
        'endTime': reservation.endTime.toIso8601String(),
        'reminderEnabled': reservation.reminderEnabled,
        'status': reservation.status.name,
      };

  static Reservation fromJson(Map<String, dynamic> json) {
    final statusName = _field<String>(json, 'status');
    final status = ReservationStatus.values.asNameMap()[statusName];
    if (status == null) {
      throw FormatException('Unknown reservation status: $statusName');
    }
    return Reservation(
      id: _field<String>(json, 'id'),
      userId: _field<String>(json, 'userId'),
      seatId: _field<String>(json, 'seatId'),
      seatCode: _field<String>(json, 'seatCode'),
      startTime: DateTime.parse(_field<String>(json, 'startTime')),
      endTime: DateTime.parse(_field<String>(json, 'endTime')),
      reminderEnabled: _field<bool>(json, 'reminderEnabled'),
      status: status,
    );
  }

  static T _field<T>(Map<String, dynamic> json, String key) {
    final value = json[key];
    if (value is T) return value;
    throw FormatException('Reservation field "$key" must be a $T');
  }
}
