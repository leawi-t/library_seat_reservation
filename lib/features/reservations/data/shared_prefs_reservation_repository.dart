import 'package:shared_preferences/shared_preferences.dart';

import '../domain/reservation.dart';
import '../domain/reservation_repository.dart';
import 'reservation_json.dart';

/// Keeps reservations in `shared_preferences`, so an active reservation
/// survives an app restart.
///
/// Every user's reservations share one JSON document under [storageKey];
/// [getReservations] filters by user. The list is small (a student books a
/// few seats a term), which is what makes key-value storage a good fit.
class SharedPrefsReservationRepository implements ReservationRepository {
  SharedPrefsReservationRepository(this._prefs);

  final SharedPreferences _prefs;

  static const String storageKey = 'reservations.v1';

  @override
  Future<List<Reservation>> getReservations(String userId) async {
    return _readAll().where((r) => r.userId == userId).toList();
  }

  @override
  Future<void> createReservation(Reservation reservation) async {
    final all = _readAll();
    final index = all.indexWhere((r) => r.id == reservation.id);
    if (index == -1) {
      all.add(reservation);
    } else {
      all[index] = reservation;
    }
    await _writeAll(all);
  }

  @override
  Future<void> cancelReservation(String reservationId) async {
    final all = _readAll();
    final index = all.indexWhere((r) => r.id == reservationId);
    if (index == -1) return;
    all[index] = all[index].copyWith(status: ReservationStatus.cancelled);
    await _writeAll(all);
  }

  /// Deletes every saved reservation (all users). Used to recover from
  /// stored data that can no longer be read.
  Future<void> clear() async {
    final removed = await _prefs.remove(storageKey);
    if (!removed) throw StateError('Could not reset reservations.');
  }

  /// A missing key is normal on first launch: it means "no reservations".
  List<Reservation> _readAll() {
    final source = _prefs.getString(storageKey);
    if (source == null) return [];
    return ReservationJson.decode(source);
  }

  Future<void> _writeAll(List<Reservation> reservations) async {
    final saved = await _prefs.setString(
      storageKey,
      ReservationJson.encode(reservations),
    );
    // setString reports a failed write with `false`; do not hide it.
    if (!saved) throw StateError('Could not save reservations.');
  }
}
