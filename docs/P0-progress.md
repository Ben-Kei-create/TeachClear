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

## Beyond mechanics / explicit misconception feedback
- Roadmap 24/26/37/48/49/62/86: 16 lessons and 32 multiple-choice questions across mechanics, heat/temperature, waves and electrical circuits. Existing IDs and question text kept unchanged. New 12 exercises include a distinct explanation for each distractor; older questions show selected and correct answers plus the existing explanation. No generated AI responses.
- Validates misconception keys against each exercise's wrong options; tests exercise all choices and assert correct-answer text plus misconception-specific feedback. Aggregate answer history identifies itself as summary-level, falls back to curriculum title when a stored lesson is absent, and displays the next scheduled date.
- Previous CI 52659571684 succeeded including actual simulator build and unit tests. This tranche's source/coverage checks passed in Linux; new iOS CI has yet to run. Qualitative educational review, numerical free-input grading, genuine per-question history and richer mastery rules remain outstanding; no schema changes or paid API use.

## Review evidence / targeted practice
- Roadmap 48/49/66: adds a separate SwiftData PracticeAttempt model, recording only graded selections from authored questions, answer keys and fixed explanations in the same save as the existing aggregate and review schedule. Old totals remain intact and historical individual answers are not fabricated. No free-text chat or network access.
- Initial question now prioritizes the most recent unresolved wrong answer from the same topic, ignoring removed questions and those subsequently answered correctly. Normal rotation continues afterwards. Date of next review shown after save, and history exposes the most recent 100 graded selections as expandable detail.
- Progress reset deletes attempt records together with aggregates. App/preview schema lists include the additive entity. Tests cover atomic aggregate/attempt persistence, wrong-answer priority and a legacy on-disk store reopening with new schema. Prior CI run 52676447498 succeeded; this tranche requires CI verification, especially schema migration. Actual prior device database migration and device UI remain unverified.

## Learning reference guides
- Roadmap 23/26/30/53/64 (partial): every one of the existing 16 lessons now has an authored learning objective, plain-language principle, formula where applicable, applicability/units notes and prerequisite IDs. Lesson details present these before practice; related prerequisite lessons link when stored, otherwise list the curriculum title. No progression lock. No schema or existing result/question-ID edits.
- Added complete guide-to-curriculum coverage validation, missing/self/cyclic/duplicate prerequisite rejection, and regression tests for valid and invalid graphs. Formula examples are introductory, scoped to their stated assumptions; no externally certified educational review.
- Prior CI (52691796842) passed, including legacy schema reopen. New source-only structural check and diff validation pass; new iOS build and accessibility/device behavior awaiting CI.

## Next-step and weekly practice summary
- Roadmap 64/65/79: Home recommends a next lesson using scheduled-review priority, correct-answer evidence for prerequisites, curriculum order, and lowest accuracy as fallback. It explains the reason and links the chosen lesson; never locks curriculum or advances progress. Empty history offers an introductory lesson immediately.
- Seven calendar days of graded question counts use actual PracticeAttempt dates, including zero-count days; legacy aggregate results are not fabricated into history. Local time-zone calendar handles date changes. A text count and per-day accessible labels accompany the bar graphic.
- Home uses a single existing-lesson fetch and an explicit result fetch, avoiding silent fetch failures and repeated full scans. No data/schema changes.
- Tests cover due priority, prerequisite evidence, initial recommendations, weak practice and seven-day calendar boundaries including a daylight-saving transition and future timestamps. Prior branch CI successful; this tranche has static validation only until the new simulator CI runs.

## Transfer questions and evidence coverage
- Roadmap 26/37/48/50 (partial)/86: expanded each of 16 existing topics from two to three questions (48 total). New questions emphasize applying conditions, selecting the correct relation, and interpreting physical quantities. All 16 new items include worked answers and two tailored misconception explanations. Old question text and curriculum IDs unchanged.
- Lesson detail now separates spaced-review progress from observed question coverage: number attempted and latest-correct among currently authored items, excluding retired items and aggregate historical results. No claim of overall mastery, no progress gate or schema change.
- Added regression test for latest outcome, retired items and empty history; exhaustive authored question tests now cover all 48. Prior 7th tranche CI canceled before execution; this cumulative tranche requires new CI. Local source/diff and question count checks passed; actual Xcode and device QA pending.

## Stable, learning-linked card collection
- Roadmap 19/51/52/53/55/56/60 (partial): stable namespace IDs for all nine existing cards, legacy named/type-matched unlocks carried forward without deleting the old records. Deterministic unlocks depend on actual distinct latest-correct questions, real recorded consecutive dates, and existing first-correct aggregate evidence. No random rewards; retired unrelated cards remain visible with honest unavailable requirements.
- Collection now exposes locked requirements, unlock count and filter, and authored formula meaning/conditions when unlocked. Chat shows a card-acquisition label. Rewards reconcile after answer save or when opening collection; a reward-save failure cannot invalidate the already-saved answer. Full transaction across reward and answer is still outstanding.
- Tests cover idempotent catalog identity, preserved legacy unlocks, distinct-question requirements, incorrect latest answer and calendar streak. No data/schema deletion or migration. Static diff validation passed; prior eighth CI canceled before steps, cumulative iOS CI still needed.

## Numeric practice without showing choices first
- Roadmap 27/43/44 (partial): selected nine authored quantitative exercises now accept typed decimal/scientific numeric values with their explicit unit and small fixed tolerance. Fullwidth Japanese keyboard digits, sign, and m/s^2 notation are supported. The choices are hidden initially for these exercises but can be revealed. Existing multiple-choice paths remain supported.
- Malformed/wrong-unit input produces a retry of the same question without recording an answer or advancing the sequence. Valid numerically wrong answers get the authored explanation; correct numeric input is canonicalized to the answer key. Only parsed numbers and known unit or authored choices are retained in graded history, never arbitrary typed text. No database schema change. This is not a general expression parser, sig-fig checker or AI grader.
- Loader checks every numeric rule maps to one question and matches its authored answer. Added tests for unit/malformed input, tolerance, canonicalization, incorrect answer and retry order. Source/diff checks pass; cumulative simulator CI still pending.

## Authored lesson notebook and selective sharing
- Roadmap 57/58/59/60 (partial): replaces hard-coded two-topic notes and indiscriminate chat dumps with the actual authored LessonGuide for every topic. Learners can optionally include any of the most recent 30 graded records from the current topic; no record is selected automatically. No raw conversation included. Preview is the exact text shared via the native ShareLink.
- Editable personal reflection drafts save locally per lesson, reopen independently and can be cleared by deleting the text. Drafts are separate from study progress; resetting progress does not delete personal notes. No SwiftData schema migration, external AI, or network write.
- Available from lesson detail and practice. Added tests for guide content, selected topic records and independent draft persistence. Local source/diff validation passed; previous cumulative CI success reported, new iOS CI remains pending.

## Evidence-based progress dashboard
- Roadmap 61/62/63/66: shows per-domain and overall counts of attempted topics, scheduled-review completions and weighted historical answer accuracy. Distinguishes unanswered (no score) from 0% correct and excludes retired topics; denominators are the current curriculum, not the number of persisted rows.
- Domain cards select a domain filter, and all, unattempted, in-progress, due and completed filters link directly to lesson detail. Explicitly labels review completion and accuracy separately instead of suggesting broad mastery. Stable StateObject avoids reloading on every redraw; uses one fetch per model and cached topic rows.
- Added pure metrics tests for weighted accuracy, unattempted and zero scores, duplicate IDs, retired records and impossible historical counts. No model schema or stored record change. Source/diff checks pass; prior cumulative CI success, this tranche requires fresh simulator CI.

## Searchable, open curriculum
- Roadmap 23/54/64/79 (partial): curriculum is searchable by Japanese concept, formula, domain/unit and authored explanatory conditions, with width/case normalization and direct lesson links. Multi-term matching stays in the bundled curriculum and does not index learner data.
- Reduces domain→unit→lesson navigation to domain→grouped lessons, showing authored formulas and actual persisted status (unanswered, in progress, due, completed), preserving free choice. Error retry and duplicate-load guard; no schema/storage mutation.
- Tests search relations and fullwidth formula matching, domain+concept query, empty and unmatched results and duplicate absence. Prior CI 1a7517f passed; new simulator CI pending. Local source/diff checks passed.

## Final review requires distinct question evidence
- Roadmap 45/48/50: final scheduled review (level 4→5) now requires a latest correct recorded answer for every currently bundled question in that topic. Repeating one answer cannot finish it; missing evidence keeps the final review due today so the remaining questions can be practiced immediately. Earlier spacing and wrong-answer behavior remain unchanged. Existing completed records are not retroactively downgraded by this change; aggregate history is preserved.
- Initial practice now prefers a currently unresolved wrong question, then a question without individual evidence, then deterministic rotation. Final-review feedback explains why it remains open and lesson detail describes the rule. This verifies coverage of authored questions, not comprehensive subject mastery.
- Tests exercise actual SwiftData final-review gating/repeated answers/remaining questions and question priority. No schema changes. Static diff validation passed, prior CI succeeded; new simulator CI pending.

## Shared preferences and permission-aware review reminders
- Roadmap 68/69/71/73/78: one SettingsViewModel is shared by app and settings, persisted theme changes now apply at app root, existing keys retained. Teacher preference remains saved but offline practice honestly uses fixed authored questions/feedback.
- Notification permission is requested only on explicit enable. Denied or revoked authorization updates the toggle to off with explanation, cancels pending app notifications, while Home review remains available. Changing time rebuilds daily and future lesson reminders from persisted review dates. Date helper is calendar-aware and refuses invalid/past timestamps; overdue lessons remain in the in-app list. Actual delivery depends on OS settings.
- Replaced inert settings actions with useful learning help and app/about information; export is available in the actual notebook. Tests exercise denied/granted/revoked permission using a scheduler spy, persisted theme/teacher, future-only date scheduling. Static diff checks passed; prior CI success, new iOS CI and real notification delivery are not verified.

## UI regression gate and strict 100-item audit
- Roadmap 9/90: replaces template UI tests with two functional XCUI scenarios (all main tabs, first offline practice with answer and review feedback). Adds stable accessibility IDs and a debug-only launch argument for a temporary in-memory SwiftData store. Release launch ignores the test argument; learner data is not reset or modified by test mode. CI now runs the real UI target together with unit tests.
- The strict 100-item evidence inventory is in [roadmap-audit-ja.md](roadmap-audit-ja.md). Last exact CI 52961313066 on 4861769 succeeded; this new UI test workflow must itself succeed before marking UI execution verified. Source/diff checks only in Linux. Real device notification, rotation, Dynamic Type, educational review and publication remain outstanding.

## Non-destructive startup storage recovery
- Roadmap 4/9: creates the same persistent SwiftData schema explicitly via a fallible StoreBootstrap; on any open/migration error, displays a recovery screen without deleting, resetting or silently replacing the store. Only an explicit retry reopens it; no detailed error containing a private path is exposed. The ordinary production store stays on disk.
- Debug-only fault injection is guarded by the already-isolated in-memory UI testing argument and fails once before successful retry. Added unit test proving no fallback/automatic retry and real UI recovery test proving Home is unavailable until a successful retry. Real corrupt/migrating device database repair and preservation require device-level verification; no destructive repair is implemented.
- Prior exact CI 53059197740 succeeded for the main-tabs/first-practice UI regression. Updated audit to 40 implemented, 35 partial, 20 unimplemented/unverified, 5 deferred. New recovery tests await simulator CI; static diff and audit count checked locally.

## Explicit persistence errors and consistent lesson records
- Roadmap 15/16/17: persistence protocol is main-actor isolated and fetch/save errors throw instead of presenting an empty result or inserting after a failed fetch. Write failures roll back; graded practice startup stops and offers retry on historical result or per-question fetch failure. A safe generic message avoids private paths. Aggregate/result and grading use newest matching legacy row, without deleting duplicates; stale card metadata cannot revoke unlocks.
- Tests inject failed reads and writes, assert prior result preserved after failed save, and verify newest duplicate is used for subsequent grading without deleting either historical row. No schema changes.
- Prior exact CI 53073613345 job 164346615549 succeeded: storeOpenFailureDoesNotFallbackAndExplicitRetryCanRecover (2.000s), testStoreFailureRequiresExplicitRetry (10.085s). Audit now 41 implemented / 34 partial / 20 unimplemented / 5 deferred. Fresh persistence CI pending; actual device data verification remains outstanding.

## CI launch smoke stabilization
- CI 53086386363 (5203f86) job 164387627420 failed overall, but all unit tests passed, including failedPracticeReadDoesNotStartWithEmptyProgress, persistenceRollsBackFailedWritesAndKeepsPreviousRecord and newestDuplicateResultIsUsedWithoutDeletingLegacyRows. The three substantive UI tests (main tabs, first practice, storage retry) passed. Only the Xcode-generated screenshot-only launch test failed one configuration (159.181 s), then passed the other three; available logs do not identify an assertion or underlying cause.
- Replaced the generated multi-configuration screenshot routine with one functional isolated launch smoke test. It asserts the initial Home recommendation appears and the recovery screen is absent. No meaningful tests skipped. Serial simulator testing avoids clone contention, timeout budget raised and failure xcresult retained for diagnosis. This is a proposed stabilization, not proof of the root cause or a new passing CI.
- Roadmap counts unchanged (41/34/20/5). Local YAML and diff checks pass. New CI must succeed before claiming cumulative success.

## Learning-card links and worked formula examples
- Roadmap 53/54: the three supported formula cards include authored worked calculations; their related learning routes and Newton's related mechanics routes link directly to shipped lessons, including while cards remain locked (study to earn). Legacy Einstein/element cards have no invented curriculum route. Stable card IDs, unlocks, and data remain unchanged.
- Added lookup validation test against real bundled topic IDs and stable card keys; added functional UI test opening Newton's second law via its locked card. Local source/diff checks passed; new card-navigation UI test awaits the simulator CI.
- Prior exact CI 53098312446 job164425258792 succeeded: isolated launch 7.743s, first practice 27.573s, main tabs 17.282s, storage recovery 8.534s, all three persistence tests passed. Audit updated 43 implemented / 33 partial / 19 unimplemented / 5 deferred.

## Direct practice from mistake history
- Roadmap 66: individual history gains an optional wrong-only filter and direct route from a wrong recorded question to the next different authored question of the same topic. Removed/retired source questions, correct records and single-question topics do not offer the route. It is labeled as a different question in the same topic, not as a generated equivalent. Starting the route does not alter history or award progress; standard grading records the next answer only.
- Answer history keeps a stable StateObject, avoids overlapping reloads and displays newest matching aggregate rather than duplicate historical rows; no stored rows removed.
- Added unit test for invalid/retired/correct routes and actual ChatViewModel preferred question entry; UI test navigates from an actual wrong answer through history to a different question. New CI pending. Prior exact CI53111164893 passed card reference unit, locked card→Newton UI (16.298s), previous first practice/tabs/recovery/launch. Audit 44 implemented / 32 partial / 19 unimplemented / 5 deferred.

## Complete authored misconception explanations and broader scalar input
- Roadmap 27/37/43 (partial): all 48 questions now have explicit feedback for each of their two distractors (96 total). Prior question strings, choices, correct indices and history keys are unchanged. The remaining 16 compatible scalar/unit problems add typed numeric practice, 25 in total; directional vector/categorical answers remain choice-based. Added typed aliases N*s, kg*m/s and °C. No unit conversion, significant-figure grading, or AI evaluation is claimed.
- Curriculum validation requires every incorrect option to have an explanation. New test checks complete distractor coverage and every numeric key, canonical alternate decimal answers and unit aliases. Static source verification passed, new simulator CI pending.
- Prior exact CI53123007068 job164502291009 passed actual mistake→different question UI (24.225s), route unit (.019s), first practice, tabs, recovery, launch; audit 44/32/19/5 retained because full roadmap items remain partial.

## Typed practice feedback and input accessibility
- Exact prior CI 53136881834 job164545650330 passed 34 Swift Testing tests and six UI tests, including numeric unit validation and retry/canonicalization, first practice and mistake-history route. All 48 authored questions retain their two distractor explanations and 25 numeric rules.
- Roadmap 37/43: typed decimal variants of a known distractor (e.g. 2.0 N vs 2 N) receive the same specific feedback and canonical choice record. Unmatched incorrect values get the existing worked explanation without assuming a misconception. No change to stored schema or question keys.
- Roadmap 74/77/90: input and send controls have explicit accessibility labels/IDs; submit dismisses the keyboard, and conversation autoscroll respects Reduce Motion. New unit and functional UI regression covers wrong unit retry without review status then correct typed answer and review status. Local diff only, new simulator CI pending; actual VoiceOver and device behavior not verified. Audit counts remain 44/32/19/5.

## Accessible force diagrams in reference lessons
- Prior exact CI 53220821365 job164810776264 passed 35 unit and 7 UI tests, including decimal distractor explanation equivalence (0.001s) and typed wrong-unit retry then correct answer UI (20.643s). The UI asserts retry without review and then correct feedback/review; specific distractor equivalence is separately proven by the unit test.
- Roadmap 28 partial: force composition and balance reference lessons display one-dimensional original worked diagrams. Signed values and resultant determine arrow direction and common scale; zero uses an origin marker only. Text labels describe directions and magnitude without reliance on color or graphics; geometry is hidden from assistive technology. Examples differ from assessment prompts; no question identifiers or history schema changes.
- Added model assertions and the existing typed practice UI journey now asserts the reference diagram and resultant text before starting. Local diff check passed; new simulator CI and actual large-text/VoiceOver verification pending. Audit 44 implemented / 33 partial / 18 unimplemented / 5 deferred.

## Searchable local notebook index
- Prior exact CI 53232894119 job164849873454 passed 36 unit and 7 UI tests: signed force diagram unit 0.001s and revised typed practice journey with resultant text 49.214s. Actual large-text/VoiceOver device verification remains open.
- Roadmap 59 partial: Home links to a local index of nonblank saved reflections in the current curriculum. Search by title or note text, including case/width-insensitive multiple terms; each result opens the actual lesson notebook for editing. Refresh on return, explicit loading/error/empty states. No automatic sharing, no raw chat, no deletion of legacy drafts or assessment rows. Restore/backup is not implemented.
- Unit search test checks blank/duplicate/retired exclusions, retained legacy draft and width-insensitive terms. UI tab journey checks actual notebook navigation. Local diff check passed; new simulator CI pending. Audit 44 implemented / 33 partial / 18 unimplemented / 5 deferred.

## Think-first self-explanation in all 16 lessons
- Prior exact CI 53245671157 job164890984948 passed 37 unit and 7 UI tests, notebook search .004s and actual Home→notebook navigation in main tabs 18.409s. Search itself was unit-tested; actual populated UI search was not tested.
- Roadmap 44 partial: 16 authored reasoning situations with two self-check criteria and a revealable conceptual explanation. Learners formulate their own reasons before seeing the explanation; the reveal can be closed. This is self-assessment only, not automatically graded, stored or counted towards mastery. Existing 48 assessment questions and all IDs remain unchanged.
- Structural test covers every lesson and checks exact stem separation; typed-practice UI test now includes hidden→shown→hidden explanation before actual practice. Local static diff checks passed; new simulator CI pending. Audit 44 implemented / 34 partial / 17 unimplemented / 5 deferred.

## Resume an interrupted unanswered offline question
- Prior exact CI 53257970496 job164930135276 passed 38 unit and 7 UI tests; self-explanation coverage unit .001s and hidden/reveal/hide typed-practice UI 47.021s.
- Roadmap 67 partial: local pending marker contains only shipped topic/question and presentation time, no learner text or chat transcript. Reopening prioritizes the valid unanswered marker unless an explicit history-review route chooses another question. A matching graded attempt after its presentation invalidates stale markers even if interrupted before clearing. Successful grading clears the matching marker; progress reset clears only the pending markers after successful persistent reset. Debug UI test launch uses an isolated in-memory marker store.
- Added persistence/reopen/retired/stale/explicit route unit test and actual back→reopen→numeric practice UI journey. No schema migrations or grading changes. Local diff check passed; new simulator CI pending. Audit 44/35/16/5; full conversation restoration and actual device interruption remain unverified.

## Explain and read mathematical relationships
- Prior exact CI 53269723554 job164967256447 passed 39 unit and 7 UI tests; pending marker reopening and route priority unit .050s, actual back→resume→typed practice 36.689s. Real device interruption and conversation restoration remain unverified.
- Roadmap 75 partial: all 14 formula-bearing lessons include authored plain-language formula meaning and units. Lesson detail visibly explains the relation and provides a single meaningful accessibility label (duplicate visible reading hidden from assistive tech); curriculum rows share the label, and explicitly opened/exported notebook reference text includes the reading. No formula or assessment changes, no learner data changes.
- Added full formula coverage assertion and actual lesson formula accessibility-label assertion before existing typed practice UI. Static diff check passed; new simulator CI and actual VoiceOver output remain pending. Audit 44/35/16/5 unchanged.
