# Final Submission — LibSpace

## What is done and what is not

### Done
- **Camera scanning:** The app uses `mobile_scanner` and `permission_handler` for desk QR codes and ISBN barcodes, handles camera-permission states and keeps manual entry available. Scanned seats are looked up by seat `code`.
- **AI study summaries:** The `prod` flavor calls Gemini (`gemini-3.5-flash-lite`) through Firebase AI Logic with App Check. It asks for consent first, labels output as AI-generated, saves only on confirmation and handles failures. `dev` and tests use a fake service.
- **Local reminders:** Reservation reminders are scheduled with `flutter_local_notifications`, with a permission notice and an in-app banner.
- **Seat expiry and security rules:** Reservations carry a `reservedUntil` lease of at most 3 hours, and `firestore.rules` restricts reserve and release to the signed-in owner. Emulator tests cover the rules.
- **Persistence, backend and book search:** Reservations, study notes and preferences persist with `shared_preferences`. Firebase Auth, Firestore seats and the Open Library API sit behind repository interfaces.
- **Flavors and release build:** Separate `dev` and `prod` application IDs, launcher icon, splash screen and required release signing.
- **Tests and CI:** GitHub Actions checks generated files, formatting, analysis, tests and a 60% coverage minimum, runs Android integration tests and builds a debug APK. The flow tests cover "must" stories 1–4 using fakes; a separate emulator test covers Auth, seats and rules.
- **Accessibility and user testing:** Automated checks and a TalkBack walkthrough on a Galaxy A36 5G are recorded in `ACCESSIBILITY.md` and `USER_TEST.md`.

### Not yet done or not yet verified
- **Green CI on the `final` tag:** Not yet confirmed. `main` passed at `397e5dc`; the tag still has to be moved to the final commit and checked.
- **Release build:** The APK tested on the device predates the merges of the camera (PR #23), seat expiry (PR #24) and Gemini (PR #25) work. It needs rebuilding and retesting.
- **Device checks:** No recorded physical retest of camera scanning, notification delivery or Gemini in a release build (which needs Play Integrity set up).
- **Outside testing:** The only recorded user test was by a team member.
- **Documentation out of date:** `RELEASE.md` and parts of `ACCESSIBILITY.md` still describe the earlier state. `DECISIONS.md` still says seat expiry is not in `main`.
- **Not implemented:** A live campus holdings source (copy counts are sample data), cloud sync for reservation history and study notes, and in-app account deletion.
- **Not verified:** Offline behavior, README setup on a clean TA machine and platforms other than Android.

## Pull requests per member

Final-stage pull requests (#18–#25). Reviews are those recorded on GitHub unless noted.

| Member (GitHub) | Pull requests authored | Pull requests reviewed |
|---|---|---|
| Leawi Taddesse (`leawi-t`) | #18 (Firestore rules, emulator tests, auth/seat fixes), #19 (flavors, release setup, accessibility), #24 (seat expiry) | #20 (changes requested, then approved), #23 (changes requested) |
| Latera Tilahun (`Laterat`) | #23 (camera scanner) | #21 and #22 (recorded in `AI_USAGE.md`, no GitHub review) |
| Nahim Teklu (`nahim13`) | #20 (integration tests and CI), #21 (local reminders), #22 (reminder, rules and coverage tests) | #19 (approved) |
| Rame Mahamat (`Ra58ad`) | #25 (Gemini study summaries) | #18 (changes requested, then approved) |

All eight were merged. GitHub shows no review for #21, #22, #24 or #25.

## Self-score

Assessed against the Final milestone plan in `PROPOSAL.md`. No point values are given because the repository has no Final rubric.

| Requirement | Status |
|---|---|
| Camera scanner, notifications and AI with consent and confirmation | Implemented; device retest pending |
| Permission and failure-state tests | Automated tests in place |
| Integration tests for every "must" story | Met, using fakes for UI flows |
| At least 60% line coverage in CI | Met on `main` |
| Dev and prod flavors | Met |
| Signed production APK or App Bundle | Built earlier; rebuild needed |
| Final documentation | Present; some files out of date |
| Green CI on the `final` tag | Not yet confirmed |

## One thing our group would change

Merge the large features earlier. PRs #21–#25 were all merged late on 30 December, the day CI failed on the tagged commit. An earlier feature freeze would leave time for reviews, a release-build retest and documentation updates.

## Analyzer and test output

GitHub Actions on `main` at `397e5dc` (30 December 2026): analyze and test, Android integration tests and debug APK build all passed.

### `flutter analyze --fatal-infos`
```text
Analyzing library_seat_reservation...
No issues found! (ran in 15.7s)
```

### `flutter test --coverage`
```text
01:53 +254: All tests passed!
Line coverage: 85.9% (2198/2560)
```
