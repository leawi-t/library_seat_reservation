import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/seat.dart';
import '../domain/seat_repository.dart';

class FirestoreSeatRepository implements SeatRepository {
  FirestoreSeatRepository({
    FirebaseFirestore? firestore,
    String? Function()? currentUserId,
    DateTime Function()? clock,
    this.collectionPath = 'seats',
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _currentUserId =
           currentUserId ?? (() => FirebaseAuth.instance.currentUser?.uid),
       _clock = clock ?? DateTime.now;

  final FirebaseFirestore _firestore;
  final String? Function() _currentUserId;
  final DateTime Function() _clock;
  final String collectionPath;

  CollectionReference<Map<String, dynamic>> get _seatsRef =>
      _firestore.collection(collectionPath);

  @override
  Future<List<Seat>> getSeats() async {
    final snapshot = await _seatsRef.orderBy('code').get();
    return snapshot.docs
        .map((doc) => _normalizeExpiry(_fromDoc(doc)))
        .toList(growable: false);
  }

  @override
  Future<Seat?> getSeatById(String id) async {
    final doc = await _seatsRef.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return _normalizeExpiry(_fromDoc(doc));
  }

  @override
  Future<Seat> reserveSeat(String id, {required DateTime until}) async {
    final uid = _currentUserId();
    if (uid == null) {
      throw StateError('Sign in required to reserve a seat.');
    }
    if (!until.isAfter(_clock())) {
      throw ArgumentError.value(
        until,
        'until',
        'Reservation expiry must be in the future.',
      );
    }

    return _firestore.runTransaction((transaction) async {
      final docRef = _seatsRef.doc(id);
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw StateError('Seat with ID $id does not exist.');
      }

      final seat = _fromDoc(snapshot);
      if (!seat.isFreeAt(_clock())) {
        throw StateError('Seat ${seat.code} is already reserved.');
      }

      transaction.update(docRef, {
        'isAvailable': false,
        'reservedBy': uid,
        'reservedUntil': Timestamp.fromDate(until),
      });
      return seat.copyWith(isAvailable: false, reservedUntil: until);
    });
  }

  @override
  Future<Seat> releaseSeat(String id) async {
    final uid = _currentUserId();
    if (uid == null) {
      throw StateError('Sign in required to release a seat.');
    }

    return _firestore.runTransaction((transaction) async {
      final docRef = _seatsRef.doc(id);
      final snapshot = await transaction.get(docRef);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw StateError('Seat with ID $id does not exist.');
      }

      final seat = _fromDoc(snapshot);
      if (seat.isAvailable) {
        throw StateError('Seat ${seat.code} is already available.');
      }
      final holder = data['reservedBy'] as String?;
      if (holder != uid) {
        throw StateError('Cannot release a seat reserved by another user.');
      }

      transaction.update(docRef, {
        'isAvailable': true,
        'reservedBy': null,
        'reservedUntil': null,
      });
      return seat.copyWith(isAvailable: true, reservedUntil: null);
    });
  }

  Seat _normalizeExpiry(Seat seat) {
    if (!seat.isAvailable && seat.isFreeAt(_clock())) {
      return seat.copyWith(isAvailable: true, reservedUntil: null);
    }
    return seat;
  }

  Seat _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data()!);
    data['id'] ??= doc.id;
    final rawUntil = data['reservedUntil'];
    if (rawUntil is Timestamp) {
      data['reservedUntil'] = rawUntil.toDate().toIso8601String();
    }
    return Seat.fromJson(data);
  }
}
