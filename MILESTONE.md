# Milestone 2 — LibSpace

## What is done and what is not

### Done
- **Local persistence:** Replaced the in-memory reservation, study-note, and preference stores used by the running app with `shared_preferences` repositories. Reservations, saved study notes, and user preferences survive app restarts; restart, malformed-data, read/write failure, and repository tests were added.
- **Firebase Authentication and Cloud Firestore:** Added email/password registration, sign-in, sign-out, and auth-state handling through `AuthRepository` / `FirebaseAuthRepository`. Seat data is loaded through `SeatRepository` / `FirestoreSeatRepository`; reserving and releasing a seat update Firestore availability in transactions.
- **Open Library REST service:** Added `OpenLibraryBookRepository` behind the book-repository interface and connected it to the app. Search and ISBN lookup use the REST API; DTO parsing is defensive, ISBNs are validated, and detail lookup requires an exact normalized ISBN match.
- **Loading, error, and empty states:** Seat browsing, book catalog/search, book details, and saved reservations display loading and error states with recovery actions, and handle empty or not-found results. Catalog search also has debounce, refresh/retry handling, and protection against stale overlapping requests.
- **Data-layer and main-flow tests:** Added repository tests using fakes/mocks for local persistence, Firebase, and Open Library. PR #16 added 9 main-story flow tests and 4 accessibility tests; the latest recorded full test run passed 205 tests.
- **README and first-pass release/accessibility documents:** Updated `README.md` with project setup, Firebase configuration, dependency/code-generation, run, and test instructions. Added `RELEASE.md`, `ACCESSIBILITY.md`, and `PRIVACY.md` with a first-pass release checklist, accessibility findings, and a data-safety table.
- **Accessibility work:** Automated checks cover Seat Browser and My reservations, including 200% text scaling. The seat-card layout was adjusted for large text. The device/TalkBack audit is still marked pending in `ACCESSIBILITY.md`.

### Not yet done (planned for Final)
- Real camera scanning with `mobile_scanner` and actual Android camera-permission handling. `FakeScannerService` still simulates permission states and scan results; manual code entry is available.
- A production Gemini/AI service. `FakeAiStudyService` still generates simulated study summaries. The in-app Gemini consent wording must be corrected to describe the current fake implementation accurately.
- Actual local notification scheduling with `flutter_local_notifications`. Reminder preferences are saved, but notifications are not scheduled.
- A live campus holdings/inventory source. ISBN-to-copy counts still come from `InMemoryCampusHoldings` sample data.
- Cloud synchronization for reservation history and saved study notes. Those records currently use local `shared_preferences`; Firestore is used for seat availability.
- Firestore emulator configuration and security-rule tests/verification. No Firestore rules file was found in the repository during this review; these remain outstanding for the final rubric and the project's proposed backend verification.
- A manual Android TalkBack audit. The current accessibility results are automated widget tests and code-review observations, not a completed physical-device audit.
- Production preparation: agreed production application ID/name, development and production flavours, emulator/local REST configuration for development, release signing/keystore, launcher branding, and a signed production APK or App Bundle.
- GitHub Actions CI and a green run on the final tag. Offline behavior, reservation-expiry behavior, account deletion/data-retention procedures, and non-Android platform support also need further verification.
- The README setup instructions have not yet been independently verified on a clean TA machine. This remains a check before claiming that rubric point in full.

## Pull requests per member

| Member (GitHub) | Pull requests authored | Pull requests reviewed |
|---|---|---|
| Leawi Taddesse (`leawi-t`) | PR #8 (move shared clock provider into `lib/core/`), PR #9 (Firebase Authentication and Firestore seat repository) | PR #16 (review feedback on flow/accessibility tests), PR #17 (review feedback on project documentation) |
| Latera (`laterat`) | PR #14 (exact ISBN lookup validation and regression test), PR #16 (main-story and accessibility coverage), PR #17 (README, privacy, accessibility and release documentation) | PR #12 (Open Library REST; requested the ISBN-match fix and approved after PR #14) |
| Nahim (`nahim13`) | PR #10 (persistent reservations, study notes and preferences), PR #11 (saved-note snackbar navigation fix), PR #15 (catalog states, error handling, debounce, refresh/retry and cover fixes) | PR #13 (Open Library book catalog states) |
| Rame (`Ra58ad`) | PR #12 (Open Library REST repository and ISBN-based book identity), PR #13 (catalog presentation states, debounce and stale-result protection; later catalog recovery fixes were consolidated in PR #15) | PR #11 (review comment on the saved-note navigation fix) |

All four members authored at least one merged Milestone 2 PR.

## Self-score

- **Local persistence correct across restarts (2 / 2):** `shared_preferences` repositories persist reservations, saved study notes, and preferences; PR #10 records restart tests that reopen the app data using a fresh container/store.
- **REST and Firebase sources behind interfaces; error and loading states handled (2 / 2):** `OpenLibraryBookRepository`, `FirebaseAuthRepository`, and `FirestoreSeatRepository` implement repository interfaces, and the data-loading screens provide loading, error/retry, and empty or not-found states.
- **Data-layer and flow tests passing (2 / 2):** Repository tests cover local persistence, Firebase, and Open Library behavior, while PR #16 records 9 passing main-story flow tests and a 205-test passing full suite.
- **README setup steps work on a TA's machine (0 / 1 — not yet verified):** The README contains clone, dependency, Firebase configuration, run, code-generation, and test steps, but no clean-machine/TA verification has been recorded yet.
- **Individual oral check (pending — up to 3 / 3):** The TA's individual Milestone 2 oral checks and scores have not been recorded here; each member should be prepared to trace, locate, and make a small change to code outside their own listed contribution.

**Current self-score: 6 / 7 group-deliverable points evidenced; 1 README point remains unverified, and the 3 individual oral points are pending.**

## One thing our group will change before Final submission

Create smaller, independently testable pull requests earlier in the week and reserve time for cross-feature integration and review. The catalog REST integration and its presentation/recovery work were developed across several related PRs (#12–#15); earlier integration checkpoints, a clean-machine README run, and repeatable CI checks would leave more time to catch interface and regression issues before the final submission.

## Analyzer and test output

### `flutter analyze --fatal-infos`
```text
Analyzing library_seat_reservation...                                   
No issues found! (ran in 13.9s)
```

### `flutter test --coverage`
```text
01:34 +205: All tests passed!   
Coverage: 1915/2199 lines (87.09%)
```


