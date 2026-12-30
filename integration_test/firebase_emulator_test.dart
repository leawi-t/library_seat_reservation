// Real Firebase Auth, Firestore and security rules, against local emulators.
// Start them first:  firebase emulators:start --only auth,firestore
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:library_seat_reservation/features/auth/data/firebase_auth_repository.dart';
import 'package:library_seat_reservation/features/seats/data/firestore_seat_repository.dart';
import 'package:library_seat_reservation/firebase_options.dart';

/// The host machine. The default suits a virtual device. For a real phone, run
/// `adb reverse` for ports 9099 and 8080 and pass
/// `--dart-define=EMULATOR_HOST=127.0.0.1`.
const host = String.fromEnvironment('EMULATOR_HOST', defaultValue: '10.0.2.2');

/// Rules forbid clients from creating seats, so seed one as the emulator owner.
Future<void> seedSeat(String projectId, String id) async {
  final client = HttpClient();
  try {
    final request = await client.patchUrl(
      Uri.parse(
        'http://$host:8080/v1/projects/$projectId'
        '/databases/(default)/documents/seats/$id',
      ),
    );
    request.headers
      ..set(HttpHeaders.authorizationHeader, 'Bearer owner')
      ..contentType = ContentType.json;
    request.write(
      jsonEncode({
        'fields': {
          'code': {'stringValue': id},
          'floorArea': {'stringValue': 'Test floor'},
          'hasPowerOutlet': {'booleanValue': true},
          'isQuietZone': {'booleanValue': false},
          'isAvailable': {'booleanValue': true},
          'reservedBy': {'nullValue': null},
        },
      }),
    );
    final response = await request.close();
    await response.drain<void>();
    expect(response.statusCode, HttpStatus.ok);
  } finally {
    client.close();
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const options = DefaultFirebaseOptions.androidDev;

  setUpAll(() async {
    await Firebase.initializeApp(options: options);
    // Without this, the plugins rewrite 127.0.0.1 to 10.0.2.2 on Android.
    await FirebaseAuth.instance.useAuthEmulator(
      host,
      9099,
      automaticHostMapping: false,
    );
    FirebaseFirestore.instance.useFirestoreEmulator(
      host,
      8080,
      automaticHostMapping: false,
    );
  });

  testWidgets('only the holder can release a reserved seat', (tester) async {
    final auth = FirebaseAuthRepository();
    final seats = FirestoreSeatRepository();
    final run = DateTime.now().microsecondsSinceEpoch;
    final seatId = 'it-$run';
    await seedSeat(options.projectId, seatId);

    await auth.registerWithEmailAndPassword(
      email: 'holder-$run@example.com',
      password: 'test-password',
    );
    await seats.reserveSeat(
      seatId,
      until: DateTime.now().add(const Duration(hours: 1)),
    );
    expect((await seats.getSeatById(seatId))!.isAvailable, isFalse);

    await auth.signOut();
    await auth.registerWithEmailAndPassword(
      email: 'other-$run@example.com',
      password: 'test-password',
    );
    // Write directly, so the security rules are tested, not the app's checks.
    await expectLater(
      FirebaseFirestore.instance.collection('seats').doc(seatId).update({
        'isAvailable': true,
        'reservedBy': null,
      }),
      throwsA(
        isA<FirebaseException>().having(
          (e) => e.code,
          'code',
          'permission-denied',
        ),
      ),
    );

    await auth.signOut();
    await auth.signInWithEmailAndPassword(
      email: 'holder-$run@example.com',
      password: 'test-password',
    );
    await seats.releaseSeat(seatId);
    expect((await seats.getSeatById(seatId))!.isAvailable, isTrue);
  });
}
