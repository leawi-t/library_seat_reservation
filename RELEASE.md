# Release checklist: LibSpace

**Status:** First release preparation
**Last reviewed:** 22 December 2026

A checked item means it has been verified against the current project or a recorded test result. An unchecked item remains incomplete or requires further verification.

## 1. Identity

- [ ] Replace the default Android application ID `com.example.library_seat_reservation` with the agreed production ID.
- [ ] Update the Android Firebase app registration and configuration to match the production application ID.
- [ ] Set the Android app display name to `LibSpace` in `AndroidManifest.xml`.
- [ ] Confirm the release version and build number. Current value: `1.0.0+1`.
- [ ] Verify that the launcher icon uses the approved LibSpace branding.
- [ ] Verify the launch screen and add custom branding if required.

## 2. Configuration

- [ ] Decide whether separate development and production flavors are needed.
- [x] Firebase project identified: `library-seat-reservation-e3e65`.
- [x] Open Library API integration identified.
- [ ] Add Firestore security rules to the repository, test them, and verify the deployed rules.
- [x] No matching debug logging calls found in the `lib/` Dart source during the first-pass search.
- [ ] Complete a broader release audit for debug output and sensitive information.
- [ ] Review committed Firebase configuration and confirm no private credentials or secrets are exposed.
- [ ] Agree on the contact email used in the Open Library HTTP `User-Agent` header.

## 3. Quality and testing

- [x] `flutter test` passed: 205 tests in the previously recorded full test run.
- [x] `flutter analyze` passed: no issues found in the previously recorded analysis run.
- [ ] Run `flutter analyze --fatal-infos` and verify the result.
- [x] Line coverage reported as 89.4% (1,892 / 2,116 lines) by `tool/coverage_summary.dart`.
- [x] Automated accessibility tests passed for the Seats and Mine tabs, including 200% text scaling.
- [ ] Complete a manual TalkBack audit and record the device and Android version in `ACCESSIBILITY.md`.
- [ ] Verify 200% text scaling on all relevant screens, not only the two automated test tabs.
- [ ] Verify light and dark theme support, or document the decision to support only the light theme.
- [ ] Review localization requirements. The current interface is English-only.
- [ ] Test offline behavior for saved reservations, study notes, seat browsing, and catalog search.
- [ ] Verify scanner behavior and permission handling. The current scanner is simulated.
- [ ] Review reservation expiry behavior and confirm that seats cannot remain unavailable after an expired reservation.
- [ ] Add CI workflows for analysis and tests, if required.

## 4. Production build

- [ ] Configure production release signing with an approved keystore.
- [ ] Verify that release builds no longer use the debug signing configuration.
- [ ] Back up the keystore securely in two separate locations.
- [ ] Keep the keystore and passwords out of Git.
- [ ] Decide whether to enable release obfuscation and retain the corresponding debug symbols.
- [ ] Generate a production APK or Android App Bundle.
- [ ] Record the final build size and verify installation on a test device.

## 5. Privacy and data protection

- [x] First-pass `PRIVACY.md` prepared using the current application implementation.
- [ ] Verify the deployed Firestore security rules and Firebase project access permissions.
- [ ] Verify Android backup behavior and whether local application data is included.
- [ ] Agree on an account-deletion contact and procedure.
- [ ] Correct the in-app Gemini consent wording so it accurately describes the current fake AI implementation.
- [ ] Recheck privacy disclosures before introducing real Gemini integration, camera functionality, or notification scheduling.
- [ ] Verify that the privacy document matches the final production implementation.

## 6. Distribution

- [ ] Prepare and verify the signed production APK or App Bundle.
- [ ] Attach the approved production artifact to the final release tag.
- [ ] Write `USER_TEST.md` with installation instructions and testing steps.
- [ ] Test installation and first launch on a clean Android device.
- [ ] Confirm the app identity, Firebase connection, and core user flows in the release build.

## 7. After release

- [ ] Decide how crash reports and production issues will be collected.
- [ ] Record tester feedback and outstanding defects.
- [ ] Tag the exact released commit.
- [ ] Keep a record of the release artifact and version.
