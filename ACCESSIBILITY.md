# Accessibility audit: LibSpace

## Audit environment

- **Device:** Galaxy A36 5G
- **Android version:** 17
- **Platforms tested:** Android only (no iOS device available)
- **Screens covered by automated tests:** Seat Browser and My reservations (Mine tab)
- **Manual TalkBack audit:** In progress (first pass done on Galaxy A36 5G; countdown retest pending)

## Automated accessibility checks

The automated accessibility tests are in `test/flows/accessibility_test.dart`.

The following checks passed:

- Android tap-target guideline.
- iOS tap-target guideline.
- Labeled tap-target guideline.
- Text contrast guideline.
- No layout overflow at 200% text scaling on a small test viewport (360 × 800 logical pixels).

**Result:** 4 accessibility tests passed: two guideline tests and two 200% text-scaling tests, covering Seat Browser and My reservations.

These are automated widget tests. They do not replace testing with Android TalkBack on a physical device or emulator.

## Code review findings and follow-up checks

| #   | Screen          | Check           | Issue or observation                                                                                                                                                             | Affected users      | Severity           | Action taken                                                                                     | TalkBack checked? |
| --- | --------------- | --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------- | ------------------ | ------------------------------------------------------------------------------------------------ | ----------------- |
| 1   | Seat Browser    | Text scale 200% | The seat-card height scales with text size. Verified with no overflow on device at maximum system font size.                                                                     | Low-vision users    | Addressed          | Retained scalable card height; confirmed no overflow on Galaxy A36 5G.                           | Yes               |
| 2   | Scanner         | Labels          | The manual code-entry field previously used only a hint with no persistent label.                                                                                                | Screen-reader users | Addressed          | Added persistent `labelText` (`Desk code` / `Book ISBN`) in `scanner_screen.dart`.               | Yes               |
| 3   | My reservations | Labels          | TalkBack read raw progress numbers (`98.0 98`) from the `LinearProgressIndicator` before the reservation details.                                                                | Screen-reader users | Addressed          | Added descriptive `Semantics(label: 'Time remaining ...')` to the countdown and excluded the decorative progress bar from semantics. | Yes (retest pending rebuild) |
| 4   | Catalog         | Labels          | The book-cover widget has the semantic label "Book cover for [title]".                                                                                                           | Screen-reader users | Minor              | Observed smooth navigation on device; no blocking issues reported.                               | Yes               |
| 5   | Seat detail     | Labels          | The seat-map placeholder previously displayed literal "[ photo / floor map ]" text to screen readers.                                                                            | Screen-reader users | Addressed          | Wrapped in `Semantics(label: 'Floor map preview for seat ...')` with `ExcludeSemantics`.         | Yes               |

## Colour and status information

Seat availability is represented with text labels such as "Available" and "Reserved", in addition to colour. Colour is therefore not the only visual signal for these seat states.

## Manual TalkBack audit

**Status: In progress** (Galaxy A36 5G, Android 17 — countdown semantics fix awaiting on-device retest; iOS not tested, no device available)

- Enabled Android TalkBack and tested Seat Browser, Seat Detail, Scanner, Catalog, and My reservations.
- Verified maximum system text size caused no layout overflow on device.
- Verified authentication flows (create account, sign in, sign out) work smoothly with TalkBack.
- Note: Full camera permission-state TalkBack testing on Scanner is pending merge of the real `mobile_scanner` / `permission_handler` workstream (currently uses `FakeScannerService`).

## Issues found only during manual testing

1. **My reservations countdown (`ActiveReservationCard`):** TalkBack announced raw progress digits (`"98.0 98"`) from `LinearProgressIndicator` before the detailed reservation info. Fixed by adding `Semantics(label: 'Time remaining ...', excludeSemantics: true)` on the countdown text and wrapping the progress bar in `ExcludeSemantics`.
2. **Scanner (`FakeScannerService`):** Tapping **Simulate scan** in Desk QR mode navigates to `seat_a101`, which shows `"Seat not found"` when that document ID is not present in the live Firestore `seats` collection. No OS camera permission prompt appears yet because real camera integration (`mobile_scanner` / `permission_handler`) is still in the Devices/AI workstream.
