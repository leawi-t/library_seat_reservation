# User Test Notes: LibSpace

## Test session

- **Who tried the app:** Leawi Taddesse (team member — internal physical-device walkthrough)
- **Device:** Samsung Galaxy A36 5G
- **OS:** Android 17
- **Build tested:** Signed production flavor (`edu.aau.libspace`) installed on device before PR #23 and PR #24 merged (TalkBack fix was retested after updating `ActiveReservationCard`)
- **Date:** December 30, 2026

> **Note:** This session records our real physical-device walkthrough by a team member. If a teammate runs a session with a non-team student before tagging `final`, add it in the section at the bottom.

## Three things the tester did

1. **Account & reservation persistence:** Created a new account, signed in, reserved an available seat, signed out, and signed back in to confirm the reservation remained held by that account.
2. **Accessibility & text-scaling walkthrough:** Enabled Android TalkBack and set system font size to maximum, then navigated across **Seat Browser**, **Seat Detail**, **Catalog**, **Scanner**, and **My reservations** to check labels, focus order, and layout overflow.
3. **Scanner & existing reservations check:** Tested tapping **Simulate scan** in Desk QR mode and looking up a book ISBN in **Scanner**, and checked older seats that had been reserved earlier (e.g., Dec 22 and the previous day) to see if they could be released or rebooked.

## Problems found and what we changed

| # | Problem found during testing | What we changed | Verified? |
| - | ---------------------------- | --------------- | --------- |
| 1 | **TalkBack announced raw progress digits (`"98.0 98"`)** from `LinearProgressIndicator` on **My reservations** before reading the reservation details. | Wrapped the countdown text in `Semantics(label: 'Time remaining ...', excludeSemantics: true)` and wrapped the decorative `LinearProgressIndicator` in `ExcludeSemantics` inside `lib/features/reservations/presentation/widgets/active_reservation_card.dart` (**PR #19**). | Yes — retested with TalkBack on Galaxy A36 5G. |
| 2 | **Old reservations stayed stuck indefinitely:** seats reserved on earlier days could not be freed or rebooked after their duration passed, and occupied seat detail screens still showed booking controls. | Added a required lease-based `reservedUntil` timestamp on `Seat` / `SeatRepository.reserveSeat`, enforced future `reservedUntil` capped at 3 hours (+5 min skew) in `firestore.rules`, treated expired holds as available on read and reclaimable on rebook, added a nearest-expiry `Timer` auto-refresh in `seats_provider.dart`, and hid booking/reminder/AI controls when `!seat.isAvailable` (**PR #24**). | Yes — Firestore emulator rules tests (5/5), `flutter analyze --fatal-infos`, and `flutter test` (243/243). |
| 3 | **Scanner simulation returned `"Seat not found"` / no camera prompt, and guests hit misleading booking errors:** `Simulate scan` navigated to `seat_a101` (not matching live Firestore seat doc IDs) with no real camera integration yet. | Merged **PR #23** (`feat/camera-scanner`) adding `DeviceScannerService` (`mobile_scanner` + `permission_handler`), live camera preview with all four permission states, and `resolveSeatRoute` to map codes like `A-101` to Firestore seat IDs. Guest booking feedback was also fixed in **PR #18** (`BookingFailure.signInRequired`) to prompt sign-in instead of showing `"seat unavailable"`. | Automated tests passed on `main`; physical retest of the merged camera build is pending final release APK check. |

## Additional checks confirmed working

- Account creation, sign-in, and sign-out worked end to end, and the seat reserved by the account stayed reserved after signing out.
- Maximum system font size caused no layout overflow on Galaxy A36 5G.
- Custom LibSpace launcher icon and matched `#F6F3EA` splash background rendered properly on device.
- *(Not tested on iOS — no iOS device available.)*

## Follow-up: optional non-team student test

- **Who:** *(to be filled if an external student tests the final APK)*
- **Device / OS:**
- **Three tasks performed:**
  1.
  2.
  3.
- **Problems found & changes made:**
