# P0 / 2026-12-30
- ChatView now obtains SwiftData ModelContext from environment and initializes its async model in a task.
- Offline practice is explicitly labeled and contains one reviewed basic question for each supplied curriculum lesson. No AI credentials or network requests are needed. Real service remains unconfigured.
- Result IDs use the legacy SHA-256 mapping consistently in chat, history, persistence, progress and home; existing result IDs are retained.
- Bundled descriptions use the Codable field name. All five bundled lessons are selectable. Review level is clamped.
- Tests cover legacy IDs, stored results and the selected offline topic.
- Static checks only in Linux; Xcode build, Simulator/real-device QA and existing database migration behavior require verification. Card catalog identity, full curriculum, real service and robust persistence error reporting remain follow-ups.

## Assessment / review batch
- One answered offline exercise is recorded together with the lesson's review date in one SwiftData save. Free questions and ungraded replies are excluded. Save errors show a retry message and roll back.
- Correct answers advance one of five levels only on first practice or the scheduled day (1, 3, 7, 14 days); additional correct answers before the due day count toward accuracy but not progress. Incorrect answers restart review for tomorrow. Manual completion button removed.
- Home observes the loaded model and refreshes on return; due lessons sort by lower accuracy, with a stable tie-break. Review notifications use the configured time and opt-in setting.
- Added schedule and in-memory SwiftData integration tests, plus a macOS runner workflow. The current Linux environment cannot run Xcode; workflow and actual Simulator tests are not verified yet.
- Offline practice still has one question per topic; this is a basic spaced practice schedule, not evidence of broad mastery. Remaining: card identity/migration, richer question sets, real AI configuration, legacy store migration and device QA.

## Curriculum / accessible assessment batch
- Roadmap 22/26/30/40/42/61/63/74: expanded mechanics to 10 lessons (20 deterministic multiple-choice exercises). All prior lesson IDs retained. New topics cover Newton's second law, friction, work/energy, momentum/impulse, and energy conservation. Every authored exercise has a worked explanation; previous attempt count rotates the starting question. This is not numerical free-entry grading or broad mastery certification.
- Curriculum loading validates distinct domain/unit/lesson IDs, exercise coverage, unique questions/options and valid answer keys. Progress denominator now comes from curriculum, not only previously saved records; absent score remains nil. Answer options wrap in vertically stacked minimum 44-point buttons with explicit accessibility labels.
- Previous assessment commit 816a8a7 passed GitHub Actions run 52642528733, including unit tests. Added tests for every question's correct/incorrect choices, feedback, rotation and duplicate curriculum rejection. This batch still requires its own Xcode CI run and actual accessibility/device testing. No network credentials or schema migration.
