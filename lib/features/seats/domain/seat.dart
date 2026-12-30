import 'package:freezed_annotation/freezed_annotation.dart';

part 'seat.freezed.dart';
part 'seat.g.dart';

@freezed
abstract class Seat with _$Seat {
  const Seat._();

  const factory Seat({
    required String id,
    required String code,
    required String floorArea,
    required bool hasPowerOutlet,
    required bool isQuietZone,
    required bool isAvailable,
    String? currentReservationId,
    DateTime? reservedUntil,
  }) = _Seat;

  factory Seat.fromJson(Map<String, dynamic> json) => _$SeatFromJson(json);

  /// True when the seat is available now, including when a previous
  /// reservation's [reservedUntil] time has already passed.
  bool isFreeAt(DateTime now) =>
      isAvailable || (reservedUntil != null && !reservedUntil!.isAfter(now));
}
