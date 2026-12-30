# LibSpace --- Library Seat Reservation

```{=html}
<p align="center">
```

`<img src="images/library_icon.png" alt="LibSpace icon" width="120" />`{=html}

```{=html}
</p>
```

LibSpace is a campus library seat reservation and book companion
application built with Flutter. It helps students browse available study
seats, reserve seats, scan seat/book codes, search for books, and manage
personal study information.

> **Current status:** The application is under active development.
> Android is the currently supported target. Campus book holdings
> currently use in-memory sample data.

## Screenshots

|                    Seat Browser                    |              Seat Detail & Booking               |                       Reservation Detail                       |
| :------------------------------------------------: | :----------------------------------------------: | :------------------------------------------------------------: |
| ![Seat browser](docs/screenshots/seat_browser.jpg) | ![Seat detail](docs/screenshots/seat_detail.jpg) | ![Reservation detail](docs/screenshots/reservation_detail.jpg) |

|           QR / Barcode Scanner           |                    Book Catalog                    |                      AI Study Summary                      |
| :--------------------------------------: | :------------------------------------------------: | :--------------------------------------------------------: |
| ![Scanner](docs/screenshots/scanner.jpg) | ![Book catalog](docs/screenshots/book_catalog.jpg) | ![AI study summary](docs/screenshots/ai_study_summary.jpg) |

Early design sketches are available in [`docs/sketches/`](docs/sketches/).

## Features

---

Feature Current implementation

---

Authentication Firebase Authentication with email
and password

Seat browsing Cloud Firestore

Seat availability Firestore transactions with bounded
reservation expiry
(`reservedUntil`)

Seat reservations Local persistent storage using
`shared_preferences`

Study notes Local persistent storage using
`shared_preferences`

User preferences Local persistent storage using
`shared_preferences`

Book search Open Library API

Campus book holdings In-memory sample data

AI study summaries Gemini API (with
`FakeAiStudyService` used in
automated tests)

Seat and book scanner Device camera scanning via
`DeviceScannerService`
(`mobile_scanner`) + manual
fallback

Reminders Local notification before a
reservation ends, with an in-app
banner (Android)

---

## Technology Stack

- **Framework:** Flutter
- **Language:** Dart (`^3.13.5`)
- **State management:** Riverpod (`flutter_riverpod`)
- **Navigation:** GoRouter (`go_router`)
- **Backend services:** Firebase Authentication and Cloud Firestore
- **AI study summaries:** Gemini API
- **Camera & permissions:** `mobile_scanner` and `permission_handler`
- **Local notifications:** `flutter_local_notifications` and
  `timezone`
- **Local storage:** SharedPreferences (`shared_preferences`)
- **Book data:** Open Library API (`http`)
- **Data models:** Freezed and JSON Serializable (`freezed`,
  `json_serializable`)

## Requirements

- Flutter SDK compatible with the Dart SDK constraint in
  `pubspec.yaml` (`^3.13.5`).
- Android SDK.
- Android device or emulator.
- Internet connection.
- A configured Firebase project for authentication and Firestore
  functionality.
- Node.js (optional, for running Firestore security rules tests).

## Getting Started

### 1. Clone the repository

```bash
git clone https://github.com/leawi-t/library_seat_reservation.git
cd library_seat_reservation
```

### 2. Install dependencies

```bash
flutter pub get
```

### 3. Configure Firebase

The repository includes Firebase configuration for the existing project:

`library-seat-reservation-e3e65`

For your own Firebase project:

1.  Create a Firebase project.
2.  Register the Android application with the appropriate application
    ID.
3.  Enable Email/Password authentication.
4.  Create a Cloud Firestore database.
5.  Configure the Flutter application using the FlutterFire CLI.
6.  Review and deploy the Firestore security rules (`firestore.rules`)
    before using real student data.

The application expects a Firestore collection named `seats`.

Each seat document should contain:

---

Field Type Description

---

`id` String Seat identifier

`code` String Human-readable seat
code

`floorArea` String Library floor or area

`hasPowerOutlet` Boolean Whether the seat has a
power outlet

`isQuietZone` Boolean Whether the seat is in
a quiet zone

`isAvailable` Boolean Whether the seat is
available

`currentReservationId` String, optional Current reservation
identifier

`reservedUntil` Timestamp/String, Bounded expiry time for
optional the active reservation

---

### 4. Run the application

Check available devices:

```bash
flutter devices
```

Run the application:

```bash
flutter run -d <device-id>
```

Replace `<device-id>` with the identifier displayed by
`flutter devices`.

You can also target specific entrypoints:

```bash
flutter run -t lib/main_dev.dart -d <device-id>
flutter run -t lib/main_prod.dart -d <device-id>
```

## Project Structure

- `lib/core/` --- shared providers, router, storage reset, theme, and
  common widgets
- `lib/features/auth/` --- Firebase Auth and in-memory auth
  repositories
- `lib/features/seats/` --- seat browser, seat detail, booking draft,
  Firestore & in-memory seat repositories
- `lib/features/reservations/` --- active reservation tracking,
  countdowns, preferences, local persistence
- `lib/features/scanner/` --- QR/camera scanner (`mobile_scanner`),
  permission handling, code parsing
- `lib/features/catalog/` --- Open Library book search, campus
  holdings, study notes, AI study summary flow
- `lib/features/notifications/` --- local notification scheduling,
  permission notices, reminder banner
- `test/` --- unit, widget, flow, accessibility, and Firestore
  security rules tests
- `integration_test/` --- Firebase emulator and main stories
  integration tests

## Code Generation

The project uses Freezed and JSON Serializable for model generation.

After changing annotated models, regenerate the generated files:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Generated `.freezed.dart` and `.g.dart` files are part of the project.

## Testing and Code Quality

The test suite uses in-memory repositories and fake services where
appropriate, so unit, widget, and flow tests do not require live
Firebase, camera hardware, Open Library, or Gemini API access. Automated
CI checks run via `.github/workflows/ci.yml`.

Check formatting:

```bash
dart format --output=none --set-exit-if-changed .
```

Run static analysis:

```bash
flutter analyze
```

Run all unit, widget, and flow tests:

```bash
flutter test
```

Run Firestore security rules tests:

```bash
cd test/firestore_rules && npm test
```

Run Firebase emulator integration tests:

```bash
flutter test integration_test/firebase_emulator_test.dart
```

Generate a coverage report:

```bash
flutter test --coverage
```

Summarize line coverage:

```bash
dart run tool/coverage_summary.dart
```

## Project Documentation

- [Milestone Summary](MILESTONE.md)
- [Architectural Decisions](DECISIONS.md)
- [Manual User Testing Log](USER_TEST.md)
- [Privacy Policy](PRIVACY.md)
- [Accessibility Audit](ACCESSIBILITY.md)
- [Release Checklist](RELEASE.md)
- [AI Usage Disclosure](AI_USAGE.md)
- [Project Proposal](PROPOSAL.md)

## Current Limitations

- Notification delivery is checked manually; automated tests use
  `FakeNotificationService`.
- Reminders may arrive late on Android 14+ unless "Alarms & reminders"
  is allowed for the app.
- UI integration flows use fakes; only Auth, seats, and Firestore
  rules are tested against emulators.
- Camera scanning, live Open Library book search, and live Gemini AI
  calls are not tested against real services in CI (automated tests
  use fakes).
- Campus book holdings currently use in-memory sample data.
- Reservations and study notes are stored locally rather than in
  Firestore.
- Android is the currently supported target; other platform
  configurations have not been fully verified.

## License

No license has been specified yet.
