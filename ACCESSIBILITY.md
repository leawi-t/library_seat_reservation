# Accessibility audit: LibSpace

## Audit environment

- **Device:** Manual device testing not yet completed
- **Android version:** Not yet recorded
- **Screens covered by automated tests:** Seat Browser and My reservations (Mine tab)
- **Manual TalkBack audit:** Pending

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

The following findings come from reviewing the implementation. They are not presented as confirmed TalkBack observations.

| #   | Screen          | Check           | Issue or observation                                                                                                                                                             | Affected users      | Severity           | Recommended action                                                                                 | TalkBack checked? |
| --- | --------------- | --------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------- | ------------------ | -------------------------------------------------------------------------------------------------- | ----------------- |
| 1   | Seat Browser    | Text scale 200% | The seat-card height now scales with text size. The automated 200% text-scaling test passes.                                                                                     | Low-vision users    | Addressed          | Retain the scalable card height and verify on a device.                                            | No                |
| 2   | Scanner         | Labels          | The manual code-entry field uses a hint but has no persistent label or explicit semantic label.                                                                                  | Screen-reader users | Makes use harder   | Add a descriptive `labelText` and verify its announcement.                                         | No                |
| 3   | My reservations | Labels          | The countdown is displayed as formatted digits. The progress indicator has the semantic label "Time remaining", but the countdown text itself has no explicit descriptive label. | Screen-reader users | Needs verification | Check how TalkBack announces the countdown. Add a descriptive semantic label if needed.            | No                |
| 4   | Catalog         | Labels          | The book-cover widget has the semantic label "Book cover for [title]". It may repeat information already announced from the adjacent book title.                                 | Screen-reader users | Minor; unconfirmed | Check the reading order and whether the cover description is useful or repetitive.                 | No                |
| 5   | Seat detail     | Labels          | The seat-map placeholder displays the literal text "[ photo / floor map ]".                                                                                                      | Screen-reader users | Minor              | Replace it with meaningful user-facing text or exclude decorative placeholder text from semantics. | No                |

## Colour and status information

Seat availability is represented with text labels such as "Available" and "Reserved", in addition to colour. Colour is therefore not the only visual signal for these seat states.

Verify the status labels and other reservation states with TalkBack during the manual audit.

## Manual TalkBack audit

**Status: Pending**

Before marking the manual audit complete:

- Record the phone or emulator model and Android version.
- Enable Android TalkBack.
- Navigate through Seat Browser, Seat Detail, Scanner, Catalog, and My reservations.
- Check that controls have meaningful names and roles.
- Check that focus order is logical and that focus is not lost.
- Check that status and error messages are announced.
- Check that the countdown communicates its meaning.
- Test large text, including 200% scaling, on the actual device.
- Check that touch targets are practical and that text remains readable.

Record actual problems below after testing. Do not mark an item as fixed and checked with TalkBack until it has been retested.

## Issues found only during manual testing

No manual TalkBack findings have been recorded yet. Update this section after completing the device audit.
