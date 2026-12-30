# Architecture and Design Decisions — LibSpace

This file records key technical decisions made during LibSpace development, why each option was chosen, and the trade-offs we accepted.

---

## 1. Feature-first layered architecture with Riverpod and abstract interfaces

- **Status:** Accepted
- **Context:** Four team members built five features in parallel (seats, auth, reservations, catalog/AI, scanner, and later notifications). We needed to keep widget tests deterministic, avoid merge conflicts, and satisfy the course layering rules.
- **Decision:** Organize `lib/features/<feature>/` into `domain/`, `data/`, and `presentation/`, keep application state in Riverpod providers with `@freezed` immutable models, and put every external dependency (`SeatRepository`, `AuthRepository`, `BookRepository`, `CampusHoldings`, `ReservationRepository`, `StudyNoteRepository`, `UserPreferencesStore`, `ScannerService`, `NotificationService`, `AiStudyService`) behind an abstract interface. `domain/` has no Flutter imports, and `presentation/` does not import plugins, HTTP, or Firebase packages directly.
- **Alternatives considered:**
  - Calling Firebase/HTTP/plugins directly from screens or notifiers (rejected: breaks offline widget tests and couples UI to vendors).
  - Layer-first folders (`lib/screens/`, `lib/services/`) (rejected: harder for four members to own separate features without stepping on each other).
- **Consequences:** Fakes and in-memory implementations are the provider defaults so `flutter test` runs completely offline; real implementations are swapped in once in `lib/bootstrap.dart`. Slightly more boilerplate per feature (interfaces + generated `.freezed.dart`/`.g.dart` files).

---

## 2. Firebase AI Logic + App Check instead of an embedded Gemini API key

- **Status:** Accepted (supersedes the `--dart-define-from-file` plan in `PROPOSAL.md`)
- **Context:** `PROPOSAL.md` originally planned to call `gemini-2.5-flash` using a Gemini API key passed via `--dart-define-from-file`. Even excluded from Git, a key compiled into a Flutter binary can be extracted and abused.
- **Decision:** Use **Firebase AI Logic** (`firebase_ai`) with **`gemini-3.5-flash-lite`** and protect requests with **Firebase App Check** (`AndroidDebugProvider` in debug builds, `AndroidPlayIntegrityProvider` in release builds). Enable `GeminiAiStudyService` only in the `prod` flavour; `dev` and tests keep `FakeAiStudyService`.
- **Alternatives considered:**
  - Shipping an API key via `--dart-define-from-file` (rejected: extractable from the APK/AAB, harder to revoke per app build).
  - Building and hosting a separate proxy backend server (rejected: extra operational overhead and hosting cost for a student project when Firebase AI Logic is already part of our Firebase stack).
- **Consequences:** Zero Gemini API keys exist in the app binary or repository. Debug builds require registering an App Check debug token in Firebase Console, and signed release builds require Play Integrity configured for `edu.aau.libspace`.

---

## 3. Consent-first, preview-before-save, and typed failures for AI summaries

- **Status:** Accepted
- **Context:** Under Google's Gemini API free tier, submitted prompts and outputs may be used to improve products and reviewed by humans. LLM output can also be slow, blocked, malformed, or factually wrong.
- **Decision:**
  - Send only book metadata (`title`, `authors`, `subjectTags`) and the user's trimmed topic (capped safely at 200 Unicode runes) as JSON separate from the system instruction. Never send ISBN, name, or email in the prompt.
  - Gate off-device requests with an explicit `AiConsentDialog` disclosing Google's free-tier review, and expose a persistent withdrawal toggle in both Preferences and Seat Detail.
  - Label every result "AI-generated" with an inaccuracy disclaimer, and never save until the student taps **Confirm & Save to Notes**.
  - Map all failure modes to sealed `AiStudyException` types (`AiConsentRequiredException`, `AiSafetyBlockedException`, `AiTimeoutException`, `AiMalformedOutputException`, `AiNetworkException`), validate JSON defensively via `AiStudyResponseDto`, and guard async replies with a `_generation` counter so stale or discarded responses are dropped.
- **Alternatives considered:**
  - Relying solely on Gemini's `responseSchema` without client-side validation (rejected: schemas do not guarantee non-empty sections or valid JSON).
  - Auto-saving generated summaries or using one generic error state (rejected: violates responsible-AI requirements and hides actionable recovery like Retry vs rephrasing).
- **Consequences:** Extra UI states and tests (`gemini_ai_study_service_test.dart`, `ai_study_stale_reply_test.dart`, `ai_study_provider_test.dart`, `book_detail_and_ai_flow_test.dart`), but every failure path is deterministic and user-safe.

---

## 4. Hybrid persistence: Cloud Firestore for shared seats, `SharedPreferences` for personal records

- **Status:** Accepted (known limitation documented for future work)
- **Context:** Seat occupancy is shared across all students and must prevent double-booking, whereas personal reservation history, saved study notes, and preferences are small records needed immediately on cold start or when campus Wi-Fi drops.
- **Decision:** Store `seats` in Cloud Firestore and update `isAvailable` / `reservedBy` inside Firestore transactions enforced by `firestore.rules` (default deny, public read, owner-checked reserve/release, tested with 5 emulator suites in `test/firestore_rules/firestore.rules.test.mjs`). Store reservations, study notes, and user preferences locally as versioned JSON in `SharedPreferences` with explicit corruption recovery ("Reset") actions.
- **Alternatives considered:**
  - Storing reservations and study notes exclusively in Firestore (rejected for M2/final timeline to guarantee instant offline access without adding sync/conflict resolution).
  - Using `drift` SQLite (rejected: the dataset is a small per-student list, so versioned JSON in `SharedPreferences` keeps setup simpler).
- **Consequences:** Fast offline rendering and reliable restart persistence, plus safe concurrent seat booking. **Trade-off:** reservations and study notes do not sync across devices (even though `firestore.rules` already defines owner-only rules for `reservations` and `studyNotes`).

---

## 5. Exact ISBN-validated book identity and separate `CampusHoldings`

- **Status:** Accepted
- **Context:** Open Library's `/search.json` returns inconsistent records (missing/invalid ISBNs, mixed-language subject headings, unrelated fallback matches) and has no knowledge of campus library shelves.
- **Decision:** Require a checksum-validated ISBN-10 or ISBN-13 as every `BookItem`'s identity (never fall back to Open Library work keys like `OL...W`). On ISBN lookup, accept only a returned document whose normalized ISBN list contains the requested ISBN. Filter out non-ASCII and common foreign-language subject headings *before* keeping four tags. Inject campus copy counts via a separate nullable `CampusHoldings` interface (`null` = unknown, `0` = known zero copies).
- **Alternatives considered:**
  - Using Open Library work keys as IDs or trusting the first search result (rejected: breaks reopening saved study notes by ISBN).
  - Truncating to the first four raw subjects (rejected: real fixtures showed foreign-language headings crowding out English topics).
  - Defaulting missing holdings to `0` (rejected: misleads students into thinking the library has no copies when holdings are simply unlisted).
- **Consequences:** Predictable book reopening across restarts (covered by `study_note_reopen_by_isbn_test.dart`) and honest availability labels. Trade-off: the foreign-language subject filter is a heuristic, not full language detection, and current campus holdings use seeded sample data (`InMemoryCampusHoldings`).

---

## 6. Two product flavours (`dev` and `prod`) with strict release signing

- **Status:** Accepted
- **Context:** We needed a safe local environment that does not pollute live Firestore or call paid/rate-limited endpoints, plus a verifiable production build for submission.
- **Decision:** Configure Android product flavours in `android/app/build.gradle.kts` (`edu.aau.libspace.dev` / "LibSpace Dev" and `edu.aau.libspace` / "LibSpace"):
  - `dev` connects to local Firebase Auth/Firestore emulators and uses `InMemoryBookRepository` + `FakeAiStudyService`.
  - `prod` connects to live Firebase, `OpenLibraryBookRepository`, `GeminiAiStudyService`, and App Check.
  - Release builds read `android/key.properties` (git-ignored) and fail the Gradle build if absent rather than falling back to debug signing.
- **Alternatives considered:**
  - Single flavour with manual flags toggled before building (rejected: easy to accidentally ship emulator/fake config or commit a signing key).
- **Consequences:** Clean separation between development/CI and production builds. `dev` tests and emulator integration tests stay safe and reproducible.

---

## 7. Device features behind interfaces with non-blocking fallbacks

- **Status:** Accepted
- **Context:** Camera and notification permissions can be denied, permanently denied, or unavailable on emulators and older/restricted devices.
- **Decision:** Wrap the camera scanner behind `ScannerService` (`mobile_scanner` + `permission_handler`, merged in PR #23) handling all four outcomes (`granted`, `denied`, `permanentlyDenied`, `unavailable`), with **manual desk-code/ISBN entry always visible**. Wrap reminders behind `NotificationService` (merged in PR #21) with an in-app banner fallback when notification permission is unavailable or denied.
- **Alternatives considered:**
  - Importing `mobile_scanner` / `permission_handler` directly into screens (rejected: breaks widget tests and violates our architecture rules).
  - Blocking check-in or booking when permissions are denied (rejected: poor UX for students on restricted devices).
- **Consequences:** Every permission outcome is unit- and widget-tested using fakes, and students are never blocked from checking in or finding a book.
