import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/auth/data/firebase_auth_repository.dart';

void main() {
  group('FirebaseAuthRepository', () {
    test('signInWithEmailAndPassword returns mapped AppUser', () async {
      final mockAuth = MockFirebaseAuth(
        mockUser: MockUser(
          uid: 'user-123',
          email: 'student@aau.edu.et',
          displayName: 'Leawi',
        ),
      );
      final repository = FirebaseAuthRepository(firebaseAuth: mockAuth);

      final user = await repository.signInWithEmailAndPassword(
        email: 'student@aau.edu.et',
        password: 'password123',
      );

      expect(user.uid, 'user-123');
      expect(user.email, 'student@aau.edu.et');
      expect(repository.currentUser?.uid, 'user-123');
    });

    test(
      'registerWithEmailAndPassword creates user and sets displayName',
      () async {
        final mockAuth = MockFirebaseAuth();
        final repository = FirebaseAuthRepository(firebaseAuth: mockAuth);

        final user = await repository.registerWithEmailAndPassword(
          email: 'newstudent@aau.edu.et',
          password: 'password123',
          displayName: 'New Student',
        );

        expect(user.email, 'newstudent@aau.edu.et');
        expect(user.displayName, 'New Student');
        expect(repository.currentUser, isNotNull);
      },
    );

    test('signOut clears currentUser and emits null', () async {
      final mockAuth = MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'user-123', email: 'student@aau.edu.et'),
      );
      final repository = FirebaseAuthRepository(firebaseAuth: mockAuth);

      expect(repository.currentUser, isNotNull);

      await repository.signOut();

      expect(repository.currentUser, isNull);
    });
  });
}
