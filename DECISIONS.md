# Architectural & Engineering Decisions: LibSpace

Last reviewed: 31 December 2026

## 1. Separate dev and prod flavors

- **Context:** Development builds that use live Firebase data or share the production package name risk corrupting live seat state, and the two builds cannot be installed side by side.
- **Decision:** Split Android builds into `dev` (`edu.aau.libspace.dev`, "LibSpace Dev") and `prod` (`edu.aau.libspace`, "LibSpace") flavors under the `env` dimension, sharing `lib/bootstrap.dart`. `dev` uses Firebase emulators and `InMemoryBookRepository`; `prod` uses live Firebase and `OpenLibraryBookRepository`.
- **Alternatives considered:** One build flavor with endpoints toggled manually in Dart (error-prone, and cannot cleanly separate display names or Firebase registrations).
- **Trade-offs:** Two Android app registrations in Firebase, and builds must pass `--flavor` and `-t`.

## 2. Fail-fast release signing

- **Context:** Default Flutter Gradle templates sign release builds with the debug key.
- **Decision:** Require `android/key.properties` for any Gradle task whose name contains `Release`, and throw a `GradleException` if it is missing. Keystores and `key.properties` stay gitignored.
- **Alternatives considered:** Falling back to the debug signing config (production artifacts must never be signed with debug keys).
- **Trade-offs:** Release builds fail on any machine or CI job without the keystore configuration.

## 3. Require sign-in for booking and enforce `reservedBy` ownership

- **Context:** Early rules let any signed-in user toggle any seat and allowed an unused `currentReservationId` field. Guests shared a `dummy-user-id`, which caused confusing "seat unavailable" errors.
- **Decision:** Tie reserve and release rules to `reservedBy == request.auth.uid`, remove `currentReservationId` from the allowed fields, align `FirestoreSeatRepository.releaseSeat` with the rules, and return `BookingFailure.signInRequired` to guests.
- **Alternatives considered:** Guest bookings through a shared ID (one guest could block or overwrite another's seat); client-side checks only (bypassable with direct Firestore calls).
- **Trade-offs:** Guests must sign in before reserving. Occupied seats without a valid `reservedBy` cannot be released from the app.

## 4. Lease-based seat expiry (`reservedUntil`) instead of scheduled Cloud Functions

> **Status:** not yet in `main`. Remove this note once the PR is merged.

- **Context:** Seats reserved in Firestore stayed locked indefinitely after the booking duration passed. The project is restricted to the Firebase Spark (free) tier, so Cloud Functions cannot be used.
- **Decision:** Store a required `reservedUntil` timestamp on every seat reservation. `firestore.rules` requires it to be in the future and at most 3 hours ahead (plus 5 minutes of clock skew). Expired holds are treated as available on read (`FirestoreSeatRepository`, `InMemorySeatRepository`), the next booking transaction can reclaim them, and a nearest-expiry timer in `seats_provider.dart` (using `clockProvider`) refreshes open screens.
- **Alternatives considered:** Scheduled Cloud Functions to reset `isAvailable` (needs the Blaze billing plan); manual release only (leaves abandoned seats stuck).
- **Trade-offs:** The stored document stays `isAvailable: false` until someone rebooks it. Existing occupied documents without `reservedUntil` do not expire and need manual release or a backfill.

## 5. Repository abstractions and an injectable clock for deterministic tests

- **Context:** Direct Firebase and wall-clock calls make widget tests need a network and become flaky.
- **Decision:** Put auth and seat access behind `AuthRepository` and `SeatRepository`, fall back to `InMemoryAuthRepository` when Firebase is not initialised, and read the time through `clockProvider`.
- **Trade-offs:** Some extra interface and wiring code, in exchange for fast, repeatable tests (mocks, fakes and fixed clocks) and emulator rule tests.

## 6. Real camera behind the `ScannerService` interface, with manual entry

- **Context:** The scanner was simulated. Tests have no camera, and users may deny permission or have no usable camera.
- **Decision:** `DeviceScannerService` (`permission_handler`) and a `mobile_scanner` preview are injected in `lib/bootstrap.dart`, while tests keep the fake. Manual code entry is always available, permission is rechecked on app resume, and the camera runs only while the Scan tab is visible.
- **Alternatives considered:** Keeping the simulated scanner (no real device feature); calling the plugins directly from the screen (hard to test).
- **Trade-offs:** Two extra plugins and `compileSdk = 37`. The camera preview itself is checked manually on a phone.

## 7. Look up scanned seats by `code`, not by document ID

- **Context:** Live seat documents have random Firestore IDs, so building `seat_a102` from a scanned `A-102` showed "Seat not found".
- **Decision:** After parsing a code, find the seat whose `code` matches and open it with its real ID.
- **Alternatives considered:** Recreating the documents with predictable IDs (manual data migration); encoding raw document IDs in the QR codes (unreadable, and no manual entry).
- **Trade-offs:** Each scan reads the seat list, which is acceptable for a small library.
