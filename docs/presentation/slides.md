# LibSpace presentation: 8 slides, 12 minutes

## 1. LibSpace: find a seat before you walk (1.5 min)
- Students search several floors for a free desk, especially one with a socket
- Reference books are only usable inside the library
- Users: commuter students, final-year researchers, exam crammers

## 2. Live demo (4 min)
1. Filter seats by power outlet, reserve one
2. Scan or type a desk code (real camera scanner with manual fallback)
3. Search the catalog, open a book
4. Generate an AI study summary and save the note
5. Error case: airplane mode, search again, tap Retry

## 3. Architecture (1.5 min)
```mermaid
flowchart TD
  P[Presentation: screens] --> S[Riverpod providers]
  S --> I[Domain: models and interfaces]
  I -.implemented by.-> D[Data]
  D --> F[Firebase Auth and Firestore]
  D --> O[Open Library REST]
  D --> L[SharedPreferences]
  D --> G[Gemini via Firebase AI Logic]
  D --> C[Camera scanner: mobile_scanner]
```
- Code we are proud of: `_guard` in `OpenLibraryBookRepository` (consistent typed error mapping for REST failures)
- Code we would change: reservations and study notes are still stored only in local `SharedPreferences` instead of syncing per user in Firestore (even though owner-only rules are already written)

## 4. Data and security (1 min, Latera)
- **Cloud:** Firebase Auth (email/password), Cloud Firestore (`seats` availability), Open Library REST (books/covers), Gemini API (`prod` only, via Firebase AI Logic + App Check)
- **Device:** `SharedPreferences` (reservations, study notes, AI consent & reminder preferences)
- **Firestore rules:** default deny; public read on `seats`, owner-checked reserve/release updates, owner-only `reservations` and `studyNotes` — 5 emulator test suites in `test/firestore_rules/firestore.rules.test.mjs` (`[confirm deployed in Firebase Console]`)

## 5. AI feature (1 min, Rame)
- `gemini-3.5-flash-lite` via Firebase AI Logic in `prod`; `FakeAiStudyService` in `dev` and tests
- Consent dialog first (discloses free-tier Google review), "AI-generated" label, saved only after explicit confirm
- Failures handled: 20 s timeout, safety/recitation/`refused: true`, malformed JSON/empty section, network/App Check errors, `QuotaExceeded`; stale/discarded replies dropped
- No Gemini API key in the app or repo; Firebase App Check protects the endpoint (debug token in debug builds, Play Integrity in release)

## 6. Device feature (1 min)
- Real camera scanner (`mobile_scanner` + `permission_handler`) behind `ScannerService`, merged in PR #23
- All 4 permission outcomes handled distinctly: `granted` (live preview), `denied` ("Grant Camera Access" re-request), `permanentlyDenied` ("Open App Settings"), `unavailable` ("Camera unavailable")
- Manual desk-code/ISBN entry always works so users are never blocked
- `routeFor()` validates camera frames without mutating error state; lifecycle listener refreshes permission after returning from Settings

## 7. Testing and process (1 min)
- **224** unit/widget tests on `origin/main` (**234** after merging `feat/ai-gemini`'s 10 AI tests), plus 5 Firestore rules emulator suites and `integration_test/main_stories_test.dart` (9 main-story flows)
- **89.6%** line coverage (1,970 / 2,199 lines, excluding generated files) from `coverage/lcov.info` — well above the 60% target
- GitHub Actions CI (`ci.yml`): `build_runner` check, `dart format`, `flutter analyze --fatal-infos`, `flutter test --coverage`, 60% gate, Android emulator integration tests, debug APK build 
- Feature branches, pull requests (#1–#23), peer review, merge commits keeping each member's history

## 8. What we learned and how we used AI (1 min, everyone)
- **Leawi:** Flavour separation (`dev` emulators/fakes vs `prod` live Firebase + App Check) keeps local work safe and tests deterministic 
- **Latera:** Automated accessibility checks catch scaling issues, but TalkBack on a real phone found raw progress-bar digits that widget tests missed 
- **Nahim:** Putting camera and permission plugins behind `ScannerService` kept all 4 permission states easy to test and review 
- **Rame:** Never trust LLM output blindly — validate JSON schemas, ignore stale async replies, and verify every API claim against the repo 
- AI drafted parts of code, tests and docs; we recorded levels, changes and verification in `AI_USAGE.md`
- **AI mistakes caught:** Claude wrongly claimed `OpenLibraryBookRepository` was missing (already on `main`); an early suggestion imported `mobile_scanner` directly into the UI; an early DTO cap dropped English subjects behind foreign-language ones
