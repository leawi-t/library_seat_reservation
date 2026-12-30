# AI feature: study summary

## What it does
User story 6. On a book's detail screen the student enters a course topic and
gets a short summary, key concepts and a note on how the book relates to the
topic. It works from the book's catalog data only, not from the text of the book.

## How it is built
| Part | Where |
|---|---|
| Interface | `AiStudyService` (`features/catalog/domain/`) |
| Real implementation | `GeminiAiStudyService`, wired in `lib/bootstrap.dart` for the `prod` flavour |
| Fake for tests | `FakeAiStudyService` (the provider default, also used by the `dev` flavour) |
| Model | `gemini-3.5-flash-lite`, Gemini Developer API through Firebase AI Logic |
| Protection | Firebase App Check. No Gemini API key is in the app or the repository |

## Data sent
Title, authors, subject tags and the typed topic (cut to 200 characters),
with a fixed instruction. The ISBN, name and email are not put in the prompt.
The Firebase SDK also sends an App Check token and, when the student is signed
in, their Firebase ID token.

## Consent and disclosure
- A dialog asks before the first request. Cancel sends nothing.
- The switch can be turned off again in My reservations (Preferences) and on
  the seat detail screen.
- On the free tier Google may use the content to improve its products, and
  human reviewers may read it. The dialog says so.
- Results carry an "AI-generated" label and a "may contain inaccuracies" line.
- Nothing is saved until the student taps "Confirm & Save to Notes".

## Failures
| Case | How it is detected | What the student sees |
|---|---|---|
| Slow | No reply in 20 s | "Response timed out", Retry |
| Refused | Safety or recitation filter, or `refused: true` | "Prompt blocked by safety filter", no Retry |
| Wrong shape | Not JSON, or an empty section | "Unreadable AI output", Retry |
| Offline, server or App Check error | Any other request exception | "Connection error", Retry |
| Usage limit | `QuotaExceeded` | A usage-limit message, Retry |

A reply that arrives after the student discarded it, or after a newer request,
is ignored.

## Tests
`gemini_ai_study_service_test.dart` (replies and failures, with a fake model),
`ai_study_stale_reply_test.dart`, `ai_study_provider_test.dart` (consent,
saving only on confirmation) and `book_detail_and_ai_flow_test.dart` (screens).
No test calls Gemini.

## Limits
- A well-formed answer can still be factually wrong. The app cannot detect
  this, so it labels the output and asks before saving.
- The model sees only catalog data.
- The free tier has usage limits.
- Google's terms require users of the Gemini API to be 18 or over.
- App Check must accept the build. A debug build needs a registered debug token.
  A release build needs Play Integrity set up for its signing certificate.
