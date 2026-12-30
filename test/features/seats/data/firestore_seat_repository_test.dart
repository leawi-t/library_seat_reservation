import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/seats/data/firestore_seat_repository.dart';

void main() {
  group('FirestoreSeatRepository', () {
    late FakeFirebaseFirestore firestore;
    late String? activeUserId;
    late DateTime now;
    late FirestoreSeatRepository repository;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      activeUserId = 'alice';
      now = DateTime.utc(2026, 12, 30, 12);
      repository = FirestoreSeatRepository(
        firestore: firestore,
        currentUserId: () => activeUserId,
        clock: () => now,
      );

      await firestore.collection('seats').doc('seat_a101').set({
        'id': 'seat_a101',
        'code': 'A-101',
        'floorArea': '1st Floor - Center',
        'hasPowerOutlet': false,
        'isQuietZone': false,
        'isAvailable': true,
        'reservedBy': null,
      });
      await firestore.collection('seats').doc('seat_b201').set({
        'id': 'seat_b201',
        'code': 'B-201',
        'floorArea': '2nd Floor - Window',
        'hasPowerOutlet': true,
        'isQuietZone': false,
        'isAvailable': true,
        'reservedBy': null,
      });
    });

    test('getSeats returns all seats ordered by code', () async {
      final seats = await repository.getSeats();

      expect(seats, hasLength(2));
      expect(seats[0].code, 'A-101');
      expect(seats[1].code, 'B-201');
    });

    test(
      'getSeatById returns seat when present and null when missing',
      () async {
        final found = await repository.getSeatById('seat_b201');
        expect(found, isNotNull);
        expect(found!.hasPowerOutlet, isTrue);

        final missing = await repository.getSeatById('missing');
        expect(missing, isNull);
      },
    );

    test(
      'reserveSeat and releaseSeat enforce owner and update Firestore',
      () async {
        final until = now.add(const Duration(hours: 2));
        final reserved = await repository.reserveSeat(
          'seat_b201',
          until: until,
        );
        expect(reserved.isAvailable, isFalse);

        final docAfterReserve = await firestore
            .collection('seats')
            .doc('seat_b201')
            .get();
        expect(docAfterReserve.data()?['isAvailable'], isFalse);
        expect(docAfterReserve.data()?['reservedBy'], 'alice');
        expect(docAfterReserve.data()?['reservedUntil'], isA<Timestamp>());

        // Reserving an already reserved seat throws StateError.
        await expectLater(
          () => repository.reserveSeat('seat_b201', until: until),
          throwsStateError,
        );

        // Another user cannot release Alice's reserved seat.
        activeUserId = 'bob';
        await expectLater(
          () => repository.releaseSeat('seat_b201'),
          throwsStateError,
        );

        // Alice can release her own seat.
        activeUserId = 'alice';
        final released = await repository.releaseSeat('seat_b201');
        expect(released.isAvailable, isTrue);

        final docAfterRelease = await firestore
            .collection('seats')
            .doc('seat_b201')
            .get();
        expect(docAfterRelease.data()?['isAvailable'], isTrue);
        expect(docAfterRelease.data()?['reservedBy'], isNull);
        expect(docAfterRelease.data()?['reservedUntil'], isNull);
      },
    );

    test('reserveSeat rejects a past or current expiry', () async {
      await expectLater(
        () => repository.reserveSeat('seat_a101', until: now),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        () => repository.reserveSeat(
          'seat_a101',
          until: now.subtract(const Duration(minutes: 1)),
        ),
        throwsA(isA<ArgumentError>()),
      );
    });

    test(
      'reserveSeat and releaseSeat throw StateError when signed out',
      () async {
        activeUserId = null;

        await expectLater(
          () => repository.reserveSeat(
            'seat_a101',
            until: now.add(const Duration(hours: 1)),
          ),
          throwsStateError,
        );
        await expectLater(
          () => repository.releaseSeat('seat_a101'),
          throwsStateError,
        );
      },
    );

    test('reserveSeat throws StateError when seat does not exist', () async {
      await expectLater(
        () => repository.reserveSeat(
          'unknown',
          until: now.add(const Duration(hours: 1)),
        ),
        throwsStateError,
      );
    });

    test('releaseSeat throws StateError when seat does not exist', () async {
      await expectLater(
        () => repository.releaseSeat('unknown'),
        throwsStateError,
      );
    });

    test(
      'releaseSeat throws StateError when seat is already available',
      () async {
        await expectLater(
          () => repository.releaseSeat('seat_a101'),
          throwsStateError,
        );
      },
    );

    test('releaseSeat throws StateError when reservedBy is missing', () async {
      await firestore.collection('seats').doc('seat_legacy').set({
        'id': 'seat_legacy',
        'code': 'L-01',
        'floorArea': '1st Floor',
        'hasPowerOutlet': false,
        'isQuietZone': false,
        'isAvailable': false,
      });

      await expectLater(
        () => repository.releaseSeat('seat_legacy'),
        throwsStateError,
      );
    });

    test(
      'expired seat becomes available and can be re-reserved by another user',
      () async {
        final expiry = now.add(const Duration(hours: 1));
        await repository.reserveSeat('seat_b201', until: expiry);

        final docAfterReserve = await firestore
            .collection('seats')
            .doc('seat_b201')
            .get();
        expect(docAfterReserve.data()?['reservedUntil'], isA<Timestamp>());

        // Still reserved before expiry.
        final beforeExpiry = await repository.getSeatById('seat_b201');
        expect(beforeExpiry!.isAvailable, isFalse);

        // Advance clock past expiry: seat appears free and Bob can reserve it.
        now = expiry.add(const Duration(minutes: 1));
        final afterExpiry = await repository.getSeatById('seat_b201');
        expect(afterExpiry!.isAvailable, isTrue);

        activeUserId = 'bob';
        final newExpiry = now.add(const Duration(hours: 2));
        final rebooked = await repository.reserveSeat(
          'seat_b201',
          until: newExpiry,
        );
        expect(rebooked.isAvailable, isFalse);

        final docAfterRebook = await firestore
            .collection('seats')
            .doc('seat_b201')
            .get();
        expect(docAfterRebook.data()?['reservedBy'], 'bob');
      },
    );
  });
}
