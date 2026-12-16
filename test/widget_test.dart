import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_seat_reservation/app.dart';
import 'package:library_seat_reservation/features/auth/data/in_memory_auth_repository.dart';
import 'package:library_seat_reservation/features/auth/presentation/auth_provider.dart';
import 'package:library_seat_reservation/features/seats/data/in_memory_seat_repository.dart';
import 'package:library_seat_reservation/features/seats/presentation/seats_provider.dart';

void main() {
  testWidgets('App smoke test loads Seat Browser screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          seatRepositoryProvider.overrideWithValue(InMemorySeatRepository()),
          authRepositoryProvider.overrideWithValue(InMemoryAuthRepository()),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Library Seats'), findsOneWidget);
    expect(find.text('Power Outlet'), findsOneWidget);
    expect(find.text('Quiet Zone'), findsOneWidget);
    expect(find.text('A-101'), findsOneWidget);
  });
}
