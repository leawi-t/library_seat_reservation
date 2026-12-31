# Privacy Policy and Data Safety: LibSpace

**Last reviewed:** 31-12-2026

## 1. About this application
LibSpace is a student project developed at Addis Ababa University.
Questions about data: **leawitad234@gmail.com**.

## 2. What is used and why
- **Email, password, optional display name:** account sign-up and sign-in
  (Firebase Authentication).
- **Seat booking:** booking stores your account ID and the booking's expiry time
  on the seat record in Cloud Firestore. Cancelling updates that record. Seat
  records can be read without signing in.
- **Camera:** used to read desk QR codes and book barcodes. The app does not
  save or upload camera images. You can type the code instead.
- **Reminders:** notifications about your reservation, scheduled on your device.
- **Book searches and ISBNs:** sent to Open Library to find books and covers.
- **AI study summaries:** after you agree, the book's title, authors, subject
  tags and your typed topic are sent to Google's Gemini API through Firebase AI
  Logic. If you are signed in, the request also carries your Firebase sign-in
  token.
- **App integrity:** Firebase App Check asks Google (Play Integrity in release
  builds) to confirm the request comes from this app.

## 3. AI and your data
We use the free tier of the Gemini API. Under
[Google's terms](https://ai.google.dev/terms), Google uses what is
submitted and generated to provide and improve its products, and human
reviewers may read it. Google says it disconnects this data from the account,
API key and project before review. **Do not type personal or sensitive
information as a study topic.** You can turn AI consent off at any time; this
stops new requests but does not delete what was already sent.

## 4. Stored on your device
SharedPreferences holds reservations (user ID, seat, times, reminder choice,
status), saved study notes, the AI consent choice and the reminder lead time.
The app does not turn off Android backup, so this data may be included in your
device backup.

## 5. Third parties
Google (Firebase Authentication, Cloud Firestore, App Check, Gemini API) and
Open Library. They also receive standard connection data such as your IP address.
The app has no advertising and no analytics package of its own.

## 6. Deleting data
- Study notes: delete each one in the app.
- Reservations: cancelling marks the record cancelled and frees the seat; it
  does not erase the record.
- Uninstalling or clearing app data removes data on the device (a device backup
  may keep a copy).
- Account: there is no in-app deletion. Contact the address above.

## 7. Permissions
| Permission | Purpose |
|---|---|
| `android.permission.INTERNET` | Firebase, Open Library and Gemini |
| `android.permission.CAMERA` | Scanning desk QR codes and book barcodes |
| `android.permission.POST_NOTIFICATIONS` | Showing reservation reminders |
| `android.permission.SCHEDULE_EXACT_ALARM` | Delivering reminders on time |
| `android.permission.RECEIVE_BOOT_COMPLETED` | Restoring reminders after a restart |

## 8. Data safety table
"Collected" means sent off the device.

| Data | Collected? | Purpose | Third party | Optional? | Encrypted in transit? | Can you delete it? |
|---|---|---|---|---|---|---|
| Email and password | Yes | Sign-in | Firebase Authentication | Yes, only to use an account | Yes (HTTPS) | No in-app deletion |
| Display name | Yes | Profile | Firebase Authentication | Yes | Yes (HTTPS) | No in-app deletion |
| Seat booking (account ID, expiry time) | Yes | Booking | Cloud Firestore | Only when booking | Yes (HTTPS) | Cancelling frees the seat |
| Search terms and ISBNs | Yes | Find books | Open Library | The first catalog query is automatic | Yes (HTTPS) | No control in the app |
| Book details and study topic | Yes | AI summary | Google Gemini API | Yes, consent required | Yes (HTTPS) | No control in the app |
| App and device integrity data | Yes | Block misuse | Google (App Check) | No | Yes (HTTPS) | No control in the app |
| Reservations | No | History | None | Created when booking | Not sent | Clear app data |
| Study notes | No | Saved study material | None | Yes | Not sent | Yes, in the app |
| Preferences | No | Remember choices | None | Yes | Not sent | Change in the app |

## 9. Changes
Updates to this policy are recorded in the repository.
