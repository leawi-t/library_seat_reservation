import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/seats/data/firestore_seat_repository.dart';

void main() {
  group('FirestoreSeatRepository', () {
    late FakeFirebaseFirestore firestore;
    late FirestoreSeatRepository repository;

    setUp(() async {
      firestore = FakeFirebaseFirestore();
      repository = FirestoreSeatRepository(firestore: firestore);

      await firestore.collection('seats').doc('seat_a101').set({
        'id': 'seat_a101',
        'code': 'A-101',
        'floorArea': '1st Floor - Center',
        'hasPowerOutlet': false,
        'isQuietZone': false,
        'isAvailable': true,
      });
      await firestore.collection('seats').doc('seat_b201').set({
        'id': 'seat_b201',
        'code': 'B-201',
        'floorArea': '2nd Floor - Window',
        'hasPowerOutlet': true,
        'isQuietZone': false,
        'isAvailable': true,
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
      'reserveSeat and releaseSeat update availability in Firestore',
      () async {
        final reserved = await repository.reserveSeat('seat_b201');
        expect(reserved.isAvailable, isFalse);

        final afterReserve = await repository.getSeatById('seat_b201');
        expect(afterReserve!.isAvailable, isFalse);

        // Reserving an already reserved seat throws StateError.
        await expectLater(
          () => repository.reserveSeat('seat_b201'),
          throwsStateError,
        );

        final released = await repository.releaseSeat('seat_b201');
        expect(released.isAvailable, isTrue);

        final afterRelease = await repository.getSeatById('seat_b201');
        expect(afterRelease!.isAvailable, isTrue);
      },
    );

    test('reserveSeat throws StateError when seat does not exist', () async {
      await expectLater(
        () => repository.reserveSeat('unknown'),
        throwsStateError,
      );
    });

    test('releaseSeat throws StateError when seat does not exist', () async {
      await expectLater(
        () => repository.releaseSeat('unknown'),
        throwsStateError,
      );
    });
  });
}
