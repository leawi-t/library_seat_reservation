# LibSpace — Library Seat Reservation

LibSpace is a campus library seat reservation and book companion application built with Flutter. It helps students browse available study seats, reserve seats, search for books, and manage personal study information.

> **Current status:** The application is under development. Android is the currently supported target. Some features, including AI-generated study summaries and camera scanning, are simulated rather than connected to production services.

## Features

| Feature               | Current implementation                                                        |
| --------------------- | ----------------------------------------------------------------------------- |
| Authentication        | Firebase Authentication with email and password                               |
| Seat browsing         | Cloud Firestore                                                               |
| Seat availability     | Firestore transactions                                                        |
| Seat reservations     | Local persistent storage using `shared_preferences`                           |
| Study notes           | Local persistent storage using `shared_preferences`                           |
| User preferences      | Local persistent storage using `shared_preferences`                           |
| Book search           | Open Library API                                                              |
| Campus book holdings  | In-memory sample data                                                         |
| AI study summaries    | Simulated using `FakeAiStudyService`                                          |
| Seat and book scanner | Simulated using `FakeScannerService`; manual code entry is supported          |
| Reminders             | Local notification before a reservation ends, with an in-app banner (Android) |

## Technology Stack

- **Framework:** Flutter
- **Language:** Dart
- **State management:** Riverpod
- **Navigation:** GoRouter
- **Backend services:** Firebase Authentication and Cloud Firestore
- **Local storage:** SharedPreferences
- **Book data:** Open Library API
- **Data models:** Freezed and JSON Serializable

## Requirements

- Flutter SDK compatible with the Dart SDK constraint in `pubspec.yaml` (`^3.13.5`).
- Android SDK.
- Android device or emulator.
- Internet connection.
- A configured Firebase project for authentication and Firestore functionality.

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

1. Create a Firebase project.
2. Register the Android application with the appropriate application ID.
3. Enable Email/Password authentication.
4. Create a Cloud Firestore database.
5. Configure the Flutter application using the FlutterFire CLI.
6. Review and configure Firestore security rules before using real student data.

The application expects a Firestore collection named `seats`.

Each seat document should contain:

| Field                  | Type             | Description                         |
| ---------------------- | ---------------- | ----------------------------------- |
| `id`                   | String           | Seat identifier                     |
| `code`                 | String           | Human-readable seat code            |
| `floorArea`            | String           | Library floor or area               |
| `hasPowerOutlet`       | Boolean          | Whether the seat has a power outlet |
| `isQuietZone`          | Boolean          | Whether the seat is in a quiet zone |
| `isAvailable`          | Boolean          | Whether the seat is available       |
| `currentReservationId` | String, optional | Current reservation identifier      |

### 4. Run the application

Check available devices:

```bash
flutter devices
```

Run the application:

```bash
flutter run -d <device-id>
```

Replace `<device-id>` with the identifier displayed by `flutter devices`.

## Code Generation

The project uses Freezed and JSON Serializable for model generation.

After changing annotated models, regenerate the generated files:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Generated `.freezed.dart` and `.g.dart` files are part of the project.

## Testing and Code Quality

The test suite uses in-memory repositories and fake services where appropriate, so tests do not require live Firebase or Open Library access.

Run static analysis:

```bash
flutter analyze
```

Run all tests:

```bash
flutter test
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

- [Privacy Policy](PRIVACY.md)
- [Accessibility Audit](ACCESSIBILITY.md)
- [Release Checklist](RELEASE.md)
- [AI Usage Disclosure](AI_USAGE.md)

## Current Limitations

- AI study summaries are simulated; no Gemini or other production AI service is connected.
- Scanner functionality is simulated; actual camera-based scanning is not implemented.
- Reminders may arrive late on Android 14+ unless "Alarms & reminders" is allowed for the app.
- Campus book holdings currently use in-memory sample data.
- Reservations and study notes are stored locally rather than in Firestore.
- Android is the currently supported target; other platform configurations have not been fully verified.

## License

No license has been specified yet.
