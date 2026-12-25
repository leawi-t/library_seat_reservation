import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/features/auth/data/firebase_auth_repository.dart';
import 'package:library_seat_reservation/features/auth/domain/auth_exception.dart';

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

    group('failure paths', () {
      test('maps invalid-credential to InvalidCredentialsException', () async {
        final repository = FirebaseAuthRepository(
          firebaseAuth: _FailingFirebaseAuth('invalid-credential'),
        );

        await expectLater(
          () => repository.signInWithEmailAndPassword(
            email: 'student@aau.edu.et',
            password: 'wrong',
          ),
          throwsA(isA<InvalidCredentialsException>()),
        );
      });

      test('maps email-already-in-use to EmailAlreadyInUseException', () async {
        final repository = FirebaseAuthRepository(
          firebaseAuth: _FailingFirebaseAuth('email-already-in-use'),
        );

        await expectLater(
          () => repository.registerWithEmailAndPassword(
            email: 'taken@aau.edu.et',
            password: 'password123',
          ),
          throwsA(isA<EmailAlreadyInUseException>()),
        );
      });

      test('maps weak-password to WeakPasswordException', () async {
        final repository = FirebaseAuthRepository(
          firebaseAuth: _FailingFirebaseAuth('weak-password'),
        );

        await expectLater(
          () => repository.registerWithEmailAndPassword(
            email: 'student@aau.edu.et',
            password: '123',
          ),
          throwsA(isA<WeakPasswordException>()),
        );
      });

      test('maps network-request-failed to AuthNetworkException', () async {
        final repository = FirebaseAuthRepository(
          firebaseAuth: _FailingFirebaseAuth('network-request-failed'),
        );

        await expectLater(
          () => repository.signInWithEmailAndPassword(
            email: 'student@aau.edu.et',
            password: 'password123',
          ),
          throwsA(isA<AuthNetworkException>()),
        );
      });

      test('maps unknown error codes to AuthUnknownException', () async {
        final repository = FirebaseAuthRepository(
          firebaseAuth: _FailingFirebaseAuth('internal-error', message: 'Boom'),
        );

        await expectLater(
          () => repository.signInWithEmailAndPassword(
            email: 'student@aau.edu.et',
            password: 'password123',
          ),
          throwsA(
            isA<AuthUnknownException>().having(
              (e) => e.message,
              'message',
              'Boom',
            ),
          ),
        );
      });
    });
  });
}

class _FailingFirebaseAuth extends Fake implements fb.FirebaseAuth {
  _FailingFirebaseAuth(this.errorCode, {this.message});

  final String errorCode;
  final String? message;

  @override
  Future<fb.UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    throw fb.FirebaseAuthException(code: errorCode, message: message);
  }

  @override
  Future<fb.UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    throw fb.FirebaseAuthException(code: errorCode, message: message);
  }
}
