# Privacy Policy and Data Safety — LibSpace

**Last reviewed:** 22 December 2026
**Project:** LibSpace — Library Seat Reservation

## 1. About this application

LibSpace is a student project developed at Addis Ababa University.

For questions about this application or its data practices, contact the project team at: **leawitad@gmail.com**.

## 2. Information collected and why

LibSpace uses the following information to provide its features:

- **Email address and password:** Used for account registration and authentication through Firebase Authentication.
- **Display name:** An optional name associated with the user's Firebase account.
- **Seat availability:** Seat reservation and cancellation operations update availability information in Cloud Firestore.
- **Book searches and ISBNs:** Sent to Open Library to retrieve book information.
- **Study information:** Book titles, ISBNs, study topics, and generated summaries are saved locally when the user confirms saving a study note.

## 3. Where information is stored and shared

### Firebase services

Firebase Authentication handles account registration and sign-in. Cloud Firestore stores seat availability information.

The Firebase project is configured under:

`library-seat-reservation-e3e65`

Firebase is operated by Google. Access to Firebase project data depends on the project's permissions and security rules. The deployed Firestore security rules have not been independently verified as part of this document.

### Open Library

Book searches and ISBN lookups are sent to Open Library through HTTPS requests. Open Library may receive the request's IP address and other standard connection information.

The application also retrieves book cover images from Open Library.

### Information stored locally

The following information is stored on the device using SharedPreferences:

- Reservation records, including user ID, seat, reservation times, reminder choice, and status.
- Saved study notes, including book details, study topics, summaries, and creation dates.
- AI consent preference and reminder lead-time preference.

These records are not stored in the application's Firebase database by the repositories currently used.

## 4. AI functionality

The current version uses a simulated AI study-summary service. It generates summaries locally using book information and the student's selected topic.

It does not currently make an actual Google Gemini API request.

However, some application screens still display a Gemini data-sharing disclosure. This wording does not accurately describe the current implementation and must be corrected before release.

## 5. Deleting information

- **Study notes:** Users can delete individual saved study notes in the application.
- **Reservations:** Users can cancel reservations. Cancellation changes the local reservation status; it does not erase the reservation record.
- **Seat availability:** Cancelling a reservation releases the corresponding seat in Firestore.
- **Preferences:** Users can change their AI consent and reminder preferences.
- **Account information:** The current application does not provide an in-app account deletion feature. An account deletion procedure must be established by the project team before production release.

Clearing application data or uninstalling the application may remove locally stored information. This does not necessarily delete Firebase account information or other server-side records.

## 6. Permissions

The Android manifest currently declares the following permission:

| Permission                    | Purpose                                         |
| ----------------------------- | ----------------------------------------------- |
| `android.permission.INTERNET` | Connects to Firebase services and Open Library. |

The current scanner implementation is simulated and does not use the device camera.

## 7. Data safety summary

In this table, **Collected** means information sent outside the device by the application.

| Data                                | Collected? | Purpose                   | Third-party service                       | Optional?                                                      | Encrypted in transit?                   | Can the user delete it?                                           |
| ----------------------------------- | ---------- | ------------------------- | ----------------------------------------- | -------------------------------------------------------------- | --------------------------------------- | ----------------------------------------------------------------- |
| Email and password                  | Yes        | Account authentication    | Firebase Authentication                   | Account required for authentication                            | Yes, through Firebase HTTPS services    | No in-app deletion                                                |
| Display name                        | Yes        | Account profile           | Firebase Authentication                   | Yes                                                            | Yes, through Firebase HTTPS services    | No in-app deletion                                                |
| Seat availability                   | Yes        | Reservation management    | Cloud Firestore                           | Only when using reservation features                           | Yes, through Firebase HTTPS services    | Seat can be released by cancellation                              |
| Book search terms and ISBNs         | Yes        | Book discovery            | Open Library                              | Search feature is optional; initial catalog query is automatic | Yes, HTTPS                              | No deletion control in app                                        |
| Local reservation records           | No         | Reservation history       | None in current repository implementation | Generated when reserving                                       | Not applicable to external transmission | Cancellation changes status; clearing app data removes local data |
| Study notes and summaries           | No         | Saved study material      | None in current repository implementation | Yes                                                            | Not applicable to external transmission | Yes, individual notes can be deleted                              |
| AI consent and reminder preferences | No         | Remember user preferences | None in current repository implementation | Yes                                                            | Not applicable to external transmission | Can be changed in Preferences                                     |

## 8. Known limitations

- The application does not currently provide in-app account deletion.
- The deployed Firestore security rules have not been verified for this review.
- The Gemini consent disclosure must be corrected to match the simulated AI implementation.
- Reservation reminders are scheduled on the device as local notifications (seat code and end time); no push service is used. The Android notification permission is requested after a student books with the reminder switched on.
- Reservation and study-note records are stored locally; cancellation does not automatically delete reservation history.
- Data retention and deletion procedures for Firebase services require further definition before production release.

## 9. Changes to this policy

Updates to this policy will be documented in the repository and reflected in relevant release notes.
