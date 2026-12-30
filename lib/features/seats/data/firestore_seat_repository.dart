import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/seat.dart';
import '../domain/seat_repository.dart';

class FirestoreSeatRepository implements SeatRepository {
  FirestoreSeatRepository({
    FirebaseFirestore? firestore,
    String? Function()? currentUserId,
    this.collectionPath = 'seats',
  }) : _firestore = firestore ?? FirebaseFirestore.instance,
       _currentUserId =
           currentUserId ?? (() => FirebaseAuth.instance.currentUser?.uid);

  final FirebaseFirestore _firestore;
  final String? Function() _currentUserId;
  final String collectionPath;

  CollectionReference<Map<String, dynamic>> get _seatsRef =>
      _firestore.collection(collectionPath);

  @override
  Future<List<Seat>> getSeats() async {
    final snapshot = await _seatsRef.orderBy('code').get();
    return snapshot.docs.map((doc) => _fromDoc(doc)).toList(growable: false);
  }

  @override
  Future<Seat?> getSeatById(String id) async {
    final doc = await _seatsRef.doc(id).get();
    if (!doc.exists || doc.data() == null) {
      return null;
    }
    return _fromDoc(doc);
  }

  @override
  Future<Seat> reserveSeat(String id) async {
    final uid = _currentUserId();
    if (uid == null) {
      throw StateError('Sign in required to reserve a seat.');
    }

    return _firestore.runTransaction((transaction) async {
      final docRef = _seatsRef.doc(id);
      final snapshot = await transaction.get(docRef);
      if (!snapshot.exists || snapshot.data() == null) {
        throw StateError('Seat with ID $id does not exist.');
      }

      final seat = _fromDoc(snapshot);
      if (!seat.isAvailable) {
        throw StateError('Seat ${seat.code} is already reserved.');
      }

      transaction.update(docRef, {'isAvailable': false, 'reservedBy': uid});
      return seat.copyWith(isAvailable: false);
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

      transaction.update(docRef, {'isAvailable': true, 'reservedBy': null});
      return seat.copyWith(isAvailable: true);
    });
  }

  Seat _fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = Map<String, dynamic>.from(doc.data()!);
    data['id'] ??= doc.id;
    return Seat.fromJson(data);
  }
}
