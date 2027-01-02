import Foundation
import SwiftData
import Testing
@testable import TeachClear

struct TeachClearTests {
    @Test func stableLessonIDPreservesPreviouslyHashedResult() {
        let expected = UUID(uuidString: "A2F0D9EA-0F7D-50D1-F53D-1DA4DBD446B7")
        // Explicit UUIDs are passed through, and text IDs remain deterministic.
        let knownID = UUID(uuidString: "12345678-1234-5678-90AB-CDEF12345678")!
        #expect(LessonIdentity.resultID(for: knownID.uuidString) == knownID)
        #expect(LessonIdentity.resultID(for: "force_balance") == LessonIdentity.resultID(for: "force_balance"))
        #expect(LessonIdentity.resultID(for: "force_balance") != LessonIdentity.resultID(for: "free_fall"))
        #expect(LessonIdentity.resultID(for: "force_balance") == expected)
    }

    @MainActor @Test func namedLessonResultRoundTrip() async throws {
        let container = try ModelContainer(for: LessonResult.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let storage = SwiftDataPersistenceService(modelContext: container.mainContext)
        let id = LessonIdentity.resultID(for: "force_balance")
        try await storage.saveLessonResult(LessonResult(id: id, correctAnswers: 3, totalQuestions: 4, lastAttempted: Date()))
        let result = try await storage.loadLessonResult(for: "force_balance")
        #expect(result?.correctAnswers == 3)
        #expect(result?.score == 0.75)
        let unrelated = try await storage.loadLessonResult(for: "free_fall")
        #expect(unrelated == nil)
    }

    @Test func offlineLessonUsesSelectedTopic() async throws {
        let topic = PhysicsLesson(id: "free_fall", title: "落体の運動", lessonDescription: nil, initialPrompt: "")
        let service = OfflinePhysicsTutorService(topic: topic)
        let response = try await service.generateResponse(for: [], teacher: .friendly)
        #expect(response.text.contains("自由落下"))
        #expect(response.suggestedReplies?.count == 3)
        let answer = ChatMessage(id: UUID(), text: "鉛直下向きに一定", sender: .student, tag: nil, timestamp: Date(), suggestedReplies: nil)
        #expect(service.checkCorrectness(userMessage: answer, previousAIMessage: response) == true)
    }
}

extension TeachClearTests {
    @Test func reviewScheduleRequiresSpacedAnswers() throws {
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000))
        let initial = AssessmentSchedule.afterAnswer(correct: true, level: 0, due: nil, now: today, calendar: calendar)
        #expect(initial.level == 1)
        let tomorrow = try #require(initial.nextReview)
        #expect(tomorrow == calendar.date(byAdding: .day, value: 1, to: today))
        let repeatAnswer = AssessmentSchedule.afterAnswer(correct: true, level: 1, due: tomorrow, now: today, calendar: calendar)
        #expect(repeatAnswer.level == 1)
        let review = AssessmentSchedule.afterAnswer(correct: true, level: 1, due: tomorrow, now: tomorrow, calendar: calendar)
        #expect(review.level == 2)
        #expect(review.nextReview == calendar.date(byAdding: .day, value: 3, to: tomorrow))
        let complete = AssessmentSchedule.afterAnswer(correct: true, level: 4, due: today, now: today, calendar: calendar)
        #expect(complete.completed)
        #expect(complete.nextReview == nil)
        let incorrect = AssessmentSchedule.afterAnswer(correct: false, level: 5, due: nil, now: today, calendar: calendar)
        #expect(!incorrect.completed)
        #expect(incorrect.level == 0)
        #expect(incorrect.nextReview == tomorrow)
    }

    @MainActor @Test func assessmentWritesResultAndReviewTogether() throws {
        let container = try ModelContainer(for: LessonData.self, LessonResult.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let topic = PhysicsLesson(id: "free_fall", title: "落体の運動", lessonDescription: nil, initialPrompt: "")
        let assessment = LearningAssessment(context: container.mainContext)
        let now = Date()
        let first = try assessment.record(topic: topic, correct: true, now: now)
        #expect(first.lesson.progress == 0.2)
        #expect(first.lesson.nextReviewDate != nil)
        _ = try assessment.record(topic: topic, correct: true, now: now)
        let context = ModelContext(container)
        let results = try context.fetch(FetchDescriptor<LessonResult>())
        let lessons = try context.fetch(FetchDescriptor<LessonData>())
        #expect(results.count == 1)
        #expect(lessons.count == 1)
        #expect(results.first?.totalQuestions == 2)
        #expect(results.first?.correctAnswers == 2)
        #expect(lessons.first?.reviewLevel == 1)
    }
}

extension TeachClearTests {
    @Test func bundledCurriculumCoversEveryExercise() async throws {
        let domains = try await JSONCurriculumDataLoader().loadCurriculum()
        let lessons = domains.flatMap(\.units).flatMap(\.lessons)
        #expect(lessons.count == 16)
        for topic in lessons {
            let exercises = try #require(OfflinePhysicsTutorService.questionBank[topic.id])
            #expect(exercises.count == 3)
            for (index, exercise) in exercises.enumerated() {
                let tutor = OfflinePhysicsTutorService(topic: topic, startingIndex: index)
                let question = try await tutor.generateResponse(for: [], teacher: .friendly)
                #expect(question.suggestedReplies == exercise.answers)
                for (answerIndex, answer) in exercise.answers.enumerated() {
                    let reply = ChatMessage(id: UUID(), text: answer, sender: .student, tag: nil, timestamp: Date(), suggestedReplies: nil)
                    #expect(tutor.checkCorrectness(userMessage: reply, previousAIMessage: question) == (answerIndex == exercise.correctIndex))
                    let explanation = try await tutor.generateResponse(for: [question, reply], teacher: .friendly)
                    #expect(explanation.text.contains(exercise.explanation))
                    #expect(explanation.text.contains("正解：" + exercise.answers[exercise.correctIndex]))
                    if let misconception = exercise.misconceptions[answerIndex] {
                        #expect(explanation.text.contains(misconception))
                    }
                    #expect(tutor.checkCorrectness(userMessage: reply, previousAIMessage: explanation) == nil)
                }
                let again = ChatMessage(id: UUID(), text: "再出題", sender: .student, tag: nil, timestamp: Date(), suggestedReplies: nil)
                let next = try await tutor.generateResponse(for: [question, again], teacher: .friendly)
                #expect(next.text != question.text)
            }
        }
    }

    @Test func duplicateLessonFailsCurriculumValidation() async throws {
        let domains = try await JSONCurriculumDataLoader().loadCurriculum()
        #expect(throws: JSONCurriculumDataLoader.CurriculumLoadingError.self) {
            try JSONCurriculumDataLoader.validate(domains + domains)
        }
    }
}

extension TeachClearTests {
    @MainActor @Test func gradedAttemptsPersistAndWrongQuestionIsPrioritized() throws {
        let container = try ModelContainer(for: LessonData.self, LessonResult.self, PracticeAttempt.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let topic = PhysicsLesson(id: "free_fall", title: "落体の運動", lessonDescription: nil, initialPrompt: "")
        let assessment = LearningAssessment(context: container.mainContext)
        let wrong = PracticeSelection(question: "Q1", selectedAnswer: "A", correctAnswer: "B", explanation: "reason")
        let right = PracticeSelection(question: "Q1", selectedAnswer: "B", correctAnswer: "B", explanation: "reason")
        let now = Date()
        _ = try assessment.record(topic: topic, correct: false, selection: wrong, now: now)
        let anotherContext = ModelContext(container)
        let attempts = try anotherContext.fetch(FetchDescriptor<PracticeAttempt>())
        #expect(attempts.count == 1)
        #expect(attempts.first?.selectedAnswer == "A")
        #expect(LearningAssessment.preferredQuestion(from: attempts, validQuestions: ["Q1"]) == "Q1")
        #expect(LearningAssessment.preferredQuestion(from: attempts, validQuestions: ["Q2"]) == nil)
        _ = try assessment.record(topic: topic, correct: true, selection: right, now: now.addingTimeInterval(1))
        let freshContext = ModelContext(container)
        let updated = try freshContext.fetch(FetchDescriptor<PracticeAttempt>())
        #expect(updated.count == 2)
        #expect(LearningAssessment.preferredQuestion(from: updated, validQuestions: ["Q1"]) == nil)
        let results = try freshContext.fetch(FetchDescriptor<LessonResult>())
        #expect(results.first?.totalQuestions == 2)
        #expect(results.first?.correctAnswers == 1)
    }

    @MainActor @Test func previousAggregateStoreReopensWithAttemptModel() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("legacy.store")
        let id = LessonIdentity.resultID(for: "free_fall")
        do {
            let old = try ModelContainer(for: LessonData.self, LessonResult.self, Card.self,
                                         configurations: ModelConfiguration(url: url))
            old.mainContext.insert(LessonResult(id: id, correctAnswers: 3, totalQuestions: 4, lastAttempted: Date()))
            try old.mainContext.save()
        }
        let upgraded = try ModelContainer(for: LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self,
                                          configurations: ModelConfiguration(url: url))
        let results = try upgraded.mainContext.fetch(FetchDescriptor<LessonResult>())
        #expect(results.first?.id == id)
        #expect(results.first?.correctAnswers == 3)
        #expect(results.first?.totalQuestions == 4)
        #expect(try upgraded.mainContext.fetch(FetchDescriptor<PracticeAttempt>()).isEmpty)
    }
}

extension TeachClearTests {
    @Test func guidesCoverEveryLessonWithoutCycles() async throws {
        let domains = try await JSONCurriculumDataLoader().loadCurriculum()
        let ids = Set(domains.flatMap(\.units).flatMap(\.lessons).map(\.id))
        #expect(LessonGuide.isValid(LessonGuide.catalog, lessonIDs: ids))
        #expect(LessonGuide.catalog["ohms_law"]?.formula == "V = IR")
        #expect(LessonGuide.catalog["series_parallel"]?.prerequisites == ["ohms_law"])
        #expect(LessonGuide.catalog["newton_second_law"]?.prerequisites.contains("force_composition") == true)
    }

    @Test func guideValidationRejectsMissingAndCyclicPrerequisites() {
        func guide(_ prerequisites: [String]) -> LessonGuide {
            LessonGuide(objective: "goal", principle: "principle", formula: nil,
                        conditions: "conditions", prerequisites: prerequisites)
        }
        #expect(LessonGuide.isValid(["a": guide([]), "b": guide(["a"])], lessonIDs: ["a", "b"]))
        #expect(!LessonGuide.isValid(["a": guide(["b"]), "b": guide(["a"])], lessonIDs: ["a", "b"]))
        #expect(!LessonGuide.isValid(["a": guide(["a"])], lessonIDs: ["a"]))
        #expect(!LessonGuide.isValid(["a": guide(["missing"])], lessonIDs: ["a"]))
        #expect(!LessonGuide.isValid(["a": guide([])], lessonIDs: ["a", "b"]))
    }
}

extension TeachClearTests {
    @Test func recommendationPrioritizesDueAndRespectsPrerequisiteEvidence() {
        let ids = ["force_balance", "force_composition", "ohms_law"]
        typealias Evidence = StudyRecommendation.Evidence
        let guides = LessonGuide.catalog
        #expect(StudyRecommendation.choose(ids, guides: guides, evidence: []) ==
                StudyRecommendation(topicID: "force_composition", reason: .firstPractice))
        let failed = Evidence(topicID: "force_composition", totalQuestions: 1, correctAnswers: 0, reviewDue: false, completed: false)
        #expect(StudyRecommendation.choose(ids, guides: guides, evidence: [failed]) ==
                StudyRecommendation(topicID: "ohms_law", reason: .firstPractice))
        let passed = Evidence(topicID: "force_composition", totalQuestions: 2, correctAnswers: 1, reviewDue: false, completed: false)
        #expect(StudyRecommendation.choose(ids, guides: guides, evidence: [passed]) ==
                StudyRecommendation(topicID: "force_balance", reason: .firstPractice))
        let due = Evidence(topicID: "ohms_law", totalQuestions: 3, correctAnswers: 1, reviewDue: true, completed: false)
        #expect(StudyRecommendation.choose(ids, guides: guides, evidence: [passed, due]) ==
                StudyRecommendation(topicID: "ohms_law", reason: .dueReview))
        let secondDue = Evidence(topicID: "force_composition", totalQuestions: 2, correctAnswers: 0, reviewDue: true, completed: false)
        #expect(StudyRecommendation.choose(ids, guides: guides, evidence: [secondDue, due]) ==
                StudyRecommendation(topicID: "force_composition", reason: .dueReview))
        #expect(StudyRecommendation.choose(["force_composition"], guides: guides, evidence: [failed]) ==
                StudyRecommendation(topicID: "force_composition", reason: .reinforce))
    }

    @Test func sevenDayCountsRespectCalendarAndExcludeFutureDates() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "America/Los_Angeles"))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 3, day: 10)))
        let now = today.addingTimeInterval(3600)
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
        let sixth = try #require(calendar.date(byAdding: .day, value: -6, to: today))
        let seventh = try #require(calendar.date(byAdding: .day, value: -7, to: today))
        let days = DailyPracticeCount.recentWeek(dates: [
            today, today.addingTimeInterval(30), yesterday, sixth, seventh, now.addingTimeInterval(60)
        ], now: now, calendar: calendar)
        #expect(days.count == 7)
        #expect(days.first?.day == sixth)
        #expect(days.last?.day == today)
        #expect(days.map(\.attempts) == [1, 0, 0, 0, 0, 1, 2])
    }
}

extension TeachClearTests {
    @MainActor @Test func questionCoverageUsesLatestOutcomeAndIgnoresOldItems() {
        let now = Date()
        func attempt(_ question: String, _ correct: Bool, _ delay: TimeInterval) -> PracticeAttempt {
            PracticeAttempt(topicID: "force_balance", question: question, selectedAnswer: correct ? "A" : "B",
                            correctAnswer: "A", explanation: "reason", isCorrect: correct, answeredAt: now.addingTimeInterval(delay))
        }
        let attempts = [
            attempt("q1", true, 0),
            attempt("q1", false, 1),
            attempt("q2", false, 0),
            attempt("q2", true, 1),
            attempt("retired", true, 2)
        ]
        #expect(QuestionCoverage.measure(questions: ["q1", "q2", "q3"], attempts: attempts) ==
                QuestionCoverage(total: 3, attempted: 2, correct: 1))
        #expect(QuestionCoverage.measure(questions: ["q1", "q2", "q3"], attempts: []) ==
                QuestionCoverage(total: 3, attempted: 0, correct: 0))
    }
}

extension TeachClearTests {
    @MainActor @Test func stableCardsPreserveLegacyUnlockWithoutDuplicatingCatalog() throws {
        let container = try ModelContainer(for: Card.self, LessonResult.self, PracticeAttempt.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let old = Card(id: UUID(), name: "オームの法則", type: .formula, rarity: 2,
                       imageName: nil, cardDescription: "legacy", formulaText: "V=IR", isUnlocked: true)
        container.mainContext.insert(old)
        try container.mainContext.save()
        let service = CardService(modelContext: container.mainContext)
        let first = try service.synchronizeCatalog()
        let second = try CardService(modelContext: container.mainContext).synchronizeCatalog()
        #expect(first.map(\.id) == second.map(\.id))
        #expect(first.count == 9)
        #expect(first.first(where: { $0.name == "オームの法則" })?.isUnlocked == true)
        #expect(try container.mainContext.fetch(FetchDescriptor<Card>()).count == 10)
    }

    @MainActor @Test func cardsRequireDistinctCorrectQuestionsAndRealDays() throws {
        let questions = try #require(OfflinePhysicsTutorService.questionBank["ohms_law"])
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let today = calendar.startOfDay(for: Date())
        func attempt(_ index: Int, _ date: Date, correct: Bool = true) -> PracticeAttempt {
            let exercise = questions[index]
            return PracticeAttempt(topicID: "ohms_law", question: exercise.question,
                selectedAnswer: exercise.answers[correct ? exercise.correctIndex : (exercise.correctIndex + 1) % exercise.answers.count],
                correctAnswer: exercise.answers[exercise.correctIndex], explanation: exercise.explanation,
                isCorrect: correct, answeredAt: date)
        }
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
        let earlier = try #require(calendar.date(byAdding: .day, value: -2, to: today))
        let same = [attempt(0, earlier), attempt(0, yesterday), attempt(0, today)]
        #expect(!CardService.earnedKeys(attempts: same, results: [], calendar: calendar).contains("ohm_law"))
        #expect(CardService.earnedKeys(attempts: same, results: [], calendar: calendar).contains("three_days"))
        let different = same + [attempt(1, today)]
        #expect(CardService.earnedKeys(attempts: different, results: [], calendar: calendar).contains("ohm_law"))
        let incorrect = different + [attempt(1, today.addingTimeInterval(1), correct: false)]
        #expect(!CardService.earnedKeys(attempts: incorrect, results: [], calendar: calendar).contains("ohm_law"))
    }
}

extension TeachClearTests {
    @Test func numericalPracticeValidatesUnitsAndLimits() throws {
        let rule = NumericPracticeRule(value: 2, unit: "A", tolerance: 0.001)
        for input in ["2 A", "2.0001A", "２ Ａ", "2e0 A"] {
            let parsed = try #require(rule.parse(input))
            #expect(rule.isCorrect(parsed))
        }
        let incorrect = try #require(rule.parse("2.1 A"))
        #expect(!rule.isCorrect(incorrect))
        for input in ["2", "2 V", "2 A extra", "NaN A", "1e999 A", "my name 2 A"] {
            #expect(rule.parse(input) == nil)
        }
        let acceleration = NumericPracticeRule(value: 3, unit: "m/s²", tolerance: 0.001)
        #expect(acceleration.parse("3 m/s^2")?.value == 3)
    }

    @Test func numericDistractorVariantsPreserveAuthoredMisconception() async throws {
        let topic = PhysicsLesson(id: "force_composition", title: "力の合成", lessonDescription: nil, initialPrompt: "")
        let tutor = OfflinePhysicsTutorService(topic: topic)
        let question = try await tutor.generateResponse(for: [], teacher: .friendly)
        func reply(_ text: String) -> ChatMessage {
            .init(id: UUID(), text: text, sender: .student, tag: nil, timestamp: Date(), suggestedReplies: nil)
        }
        let choice = try #require(tutor.selection(userMessage: reply("2 N"), previousAIMessage: question))
        let typed = try #require(tutor.selection(userMessage: reply("2.0 N"), previousAIMessage: question))
        #expect(!typed.isCorrect)
        #expect(typed.selectedAnswer == choice.selectedAnswer)
        #expect(typed.explanation == choice.explanation)
        #expect(typed.explanation.contains("同方向の力は引き算しません。"))
        let unrelated = try #require(tutor.selection(userMessage: reply("2.1 N"), previousAIMessage: question))
        #expect(!unrelated.isCorrect)
        #expect(!unrelated.explanation.contains("同方向の力は引き算しません。"))
    }

    @Test func numericResponseRetriesWithoutScoringAndCanonicalizesCorrectAnswers() async throws {
        let topic = PhysicsLesson(id: "ohms_law", title: "オームの法則", lessonDescription: nil, initialPrompt: "")
        let tutor = OfflinePhysicsTutorService(topic: topic)
        let question = try await tutor.generateResponse(for: [], teacher: .friendly)
        #expect(tutor.numericRule(for: question)?.unit == "A")
        func reply(_ text: String) -> ChatMessage {
            .init(id: UUID(), text: text, sender: .student, tag: nil, timestamp: Date(), suggestedReplies: nil)
        }
        let invalid = reply("2 V")
        #expect(tutor.selection(userMessage: invalid, previousAIMessage: question) == nil)
        let retry = try await tutor.generateResponse(for: [question, invalid], teacher: .friendly)
        #expect(retry.text.hasPrefix(OfflinePhysicsTutorService.numericRetryPrefix))
        let valid = reply("2.0 A")
        let record = try #require(tutor.selection(userMessage: valid, previousAIMessage: retry))
        #expect(record.selectedAnswer == "2 A")
        #expect(record.isCorrect)
        let wrong = try #require(tutor.selection(userMessage: reply("5 A"), previousAIMessage: retry))
        #expect(!wrong.isCorrect)
        #expect(wrong.explanation.contains("I = V/R"))
        let feedback = try await tutor.generateResponse(for: [question, invalid, retry, valid], teacher: .friendly)
        let next = try await tutor.generateResponse(for: [question, invalid, retry, valid, feedback, reply("再出題")], teacher: .friendly)
        #expect(next.text.contains("抵抗一定で電圧を2倍"))
    }
}

extension TeachClearTests {
    @MainActor @Test func notesUseAuthoredGuideAndOnlySelectedLessonRecords() {
        let lesson = PhysicsLesson(id: "ohms_law", title: "オームの法則", lessonDescription: nil, initialPrompt: "")
        let now = Date()
        let selected = PracticeAttempt(topicID: "ohms_law", question: "選んだ問題", selectedAnswer: "2 A",
                                       correctAnswer: "2 A", explanation: "I=V/R", isCorrect: true, answeredAt: now)
        let other = PracticeAttempt(topicID: "free_fall", question: "他の単元の問題", selectedAnswer: "A",
                                    correctAnswer: "B", explanation: "other", isCorrect: false, answeredAt: now)
        let service = NotesService()
        let guideOnly = service.summary(for: lesson, selectedAttempts: [], reflection: "")
        #expect(guideOnly.contains("V = IR"))
        #expect(!guideOnly.contains("選択した確認問題"))
        let summary = service.summary(for: lesson, selectedAttempts: [selected, other], reflection: "自分の考え")
        #expect(summary.contains("選んだ問題"))
        #expect(summary.contains("自分の考え"))
        #expect(!summary.contains("他の単元の問題"))
    }

    @MainActor @Test func noteDraftStorePreservesIndependentLessonEdits() throws {
        let suite = "teachclear.tests.notes." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = NoteDraftStore(defaults: defaults)
        store.save("力のノート", lessonID: "force_balance")
        store.save("電気のノート", lessonID: "ohms_law")
        let reopened = NoteDraftStore(defaults: defaults)
        #expect(reopened.load(lessonID: "force_balance") == "力のノート")
        #expect(reopened.load(lessonID: "ohms_law") == "電気のノート")
        reopened.save("", lessonID: "force_balance")
        #expect(reopened.load(lessonID: "force_balance").isEmpty)
        #expect(reopened.load(lessonID: "ohms_law") == "電気のノート")
    }
}

extension TeachClearTests {
    @Test func progressMetricsSeparateUnansweredCompletionAndWeightedAccuracy() {
        typealias Evidence = ProgressMetrics.Evidence
        let evidence = [
            Evidence(topicID: "a", completed: true, totalAnswers: 10, correctAnswers: 9),
            Evidence(topicID: "b", completed: false, totalAnswers: 2, correctAnswers: 0),
            Evidence(topicID: "retired", completed: true, totalAnswers: 100, correctAnswers: 100)
        ]
        let metrics = ProgressMetrics.summarize(topicIDs: ["a", "b", "c", "c"], evidence: evidence)
        #expect(metrics.totalLessons == 3)
        #expect(metrics.attemptedLessons == 2)
        #expect(metrics.completedLessons == 1)
        #expect(metrics.totalAnswers == 12)
        #expect(metrics.correctAnswers == 9)
        #expect(metrics.accuracy == 0.75)
        #expect(abs(metrics.completion - 1.0 / 3.0) < 0.001)
        let unattempted = ProgressMetrics.summarize(topicIDs: ["c"], evidence: evidence)
        #expect(unattempted.accuracy == nil)
        #expect(unattempted.attemptedLessons == 0)
        #expect(ProgressMetrics.summarize(topicIDs: ["b"], evidence: evidence).accuracy == 0)
    }

    @Test func progressMetricsClampMalformedHistoricalCounts() {
        let evidence = [
            ProgressMetrics.Evidence(topicID: "a", completed: false, totalAnswers: 2, correctAnswers: 9),
            ProgressMetrics.Evidence(topicID: "b", completed: false, totalAnswers: -1, correctAnswers: -3)
        ]
        let metrics = ProgressMetrics.summarize(topicIDs: ["a", "b"], evidence: evidence)
        #expect(metrics.totalAnswers == 2)
        #expect(metrics.correctAnswers == 2)
        #expect(metrics.accuracy == 1)
    }
}

extension TeachClearTests {
    @Test func curriculumSearchMatchesConceptFormulaAndDomain() async throws {
        let domains = try await JSONCurriculumDataLoader().loadCurriculum()
        let formula = CurriculumSearch.search("V=IR", domains: domains)
        #expect(formula.map(\.id).contains("ohms_law"))
        let width = CurriculumSearch.search("Ｖ＝ＩＲ", domains: domains)
        #expect(width.map(\.id) == formula.map(\.id))
        let concept = CurriculumSearch.search("電磁気 並列", domains: domains)
        #expect(concept.map(\.id) == ["series_parallel"])
        let conditions = CurriculumSearch.search("空気抵抗", domains: domains)
        #expect(conditions.map(\.id).contains("free_fall"))
        #expect(CurriculumSearch.search("該当なしXYZ", domains: domains).isEmpty)
        #expect(CurriculumSearch.search("  ", domains: domains).isEmpty)
        let electricity = CurriculumSearch.search("電磁気", domains: domains)
        #expect(Set(electricity.map(\.id)).count == electricity.count)
        #expect(Set(electricity.map(\.id)) == ["ohms_law", "series_parallel"])
    }
}

extension TeachClearTests {
    @MainActor @Test func finalReviewRequiresCurrentDistinctCorrectQuestions() throws {
        let container = try ModelContainer(for: LessonData.self, LessonResult.self, PracticeAttempt.self,
                                           configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let topic = PhysicsLesson(id: "ohms_law", title: "オームの法則", lessonDescription: nil, initialPrompt: "")
        let questions = try #require(OfflinePhysicsTutorService.questionBank[topic.id])
        let today = Calendar.current.startOfDay(for: Date())
        let lesson = LessonData(id: LessonIdentity.resultID(for: topic.id), name: topic.title,
                                progress: 0.8, isCompleted: false, physicsLesson: topic,
                                lastStudied: today, reviewLevel: 4, nextReviewDate: today)
        container.mainContext.insert(lesson)
        try container.mainContext.save()
        let assessment = LearningAssessment(context: container.mainContext)
        func selection(_ index: Int) -> PracticeSelection {
            let exercise = questions[index]
            return PracticeSelection(question: exercise.question, selectedAnswer: exercise.answers[exercise.correctIndex],
                                     correctAnswer: exercise.answers[exercise.correctIndex], explanation: exercise.explanation)
        }
        for offset in 0...2 {
            let result = try assessment.record(topic: topic, correct: true, selection: selection(0),
                                               now: today.addingTimeInterval(Double(offset)))
            #expect(result.needsCoverage)
            #expect(result.lesson.reviewLevel == 4)
            #expect(!result.lesson.isCompleted)
            #expect(result.lesson.nextReviewDate == today)
        }
        _ = try assessment.record(topic: topic, correct: true, selection: selection(1), now: today.addingTimeInterval(3))
        let final = try assessment.record(topic: topic, correct: true, selection: selection(2), now: today.addingTimeInterval(4))
        #expect(final.lesson.isCompleted)
        #expect(final.lesson.progress == 1)
        #expect(final.lesson.nextReviewDate == nil)
        #expect(final.result.totalQuestions == 5)
        #expect(!final.needsCoverage)
    }

    @MainActor @Test func reviewQuestionPriorityPrefersUnresolvedThenUnseen() {
        let now = Date()
        func attempt(_ question: String, _ correct: Bool, _ offset: TimeInterval = 0) -> PracticeAttempt {
            PracticeAttempt(topicID: "topic", question: question, selectedAnswer: correct ? "A" : "B",
                            correctAnswer: "A", explanation: "reason", isCorrect: correct, answeredAt: now.addingTimeInterval(offset))
        }
        let questions = ["q1", "q2", "q3"]
        #expect(LearningAssessment.startingQuestionIndex(questions: questions, attempts: [], fallback: 2) == 0)
        #expect(LearningAssessment.startingQuestionIndex(questions: questions, attempts: [attempt("q1", true)], fallback: 0) == 1)
        let wrong = [attempt("q1", true), attempt("q3", false)]
        #expect(LearningAssessment.startingQuestionIndex(questions: questions, attempts: wrong, fallback: 0) == 2)
        #expect(LearningAssessment.startingQuestionIndex(questions: questions, attempts: wrong + [attempt("q3", true, 1)], fallback: 0) == 1)
    }
}

private final class ReminderSchedulerSpy: ReminderScheduler {
    var allow = false
    var authorizationRequests = 0
    var dailySchedules = 0
    var reviewSchedules = 0
    var cancellations = 0

    func requestAuthorization() async throws -> Bool { authorizationRequests += 1; return allow }
    func isAuthorized() async -> Bool { allow }
    func scheduleDailyReminder(at components: DateComponents) { dailySchedules += 1 }
    func scheduleReviewReminder(for lesson: LessonData, at date: Date) { reviewSchedules += 1 }
    func cancelReminder(identifier: String) {}
    func cancelAll() { cancellations += 1 }
}

extension TeachClearTests {
    @Test func reviewReminderDateIsFutureOnlyAndRespectsLocalCalendar() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 30, hour: 15)))
        let today = calendar.startOfDay(for: now)
        let tomorrow = try #require(calendar.date(byAdding: .day, value: 1, to: today))
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
        #expect(ReviewReminderDate.next(due: today, hour: 14, minute: 0, now: now, calendar: calendar) == nil)
        #expect(ReviewReminderDate.next(due: yesterday, hour: 19, minute: 0, now: now, calendar: calendar) == nil)
        let next = try #require(ReviewReminderDate.next(due: tomorrow, hour: 19, minute: 30, now: now, calendar: calendar))
        #expect(calendar.component(.hour, from: next) == 19)
        #expect(calendar.component(.minute, from: next) == 30)
        #expect(calendar.isDate(next, inSameDayAs: tomorrow))
    }

    @MainActor @Test func notificationPermissionDenialAndSettingsPersistence() async throws {
        let suite = "teachclear.tests.settings." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let spy = ReminderSchedulerSpy()
        let settings = SettingsViewModel(reminderScheduler: spy, defaults: defaults)
        #expect(spy.authorizationRequests == 0)
        await settings.setNotificationsEnabled(true, lessons: [])
        #expect(!settings.notificationEnabled)
        #expect(spy.dailySchedules == 0)
        #expect(settings.notificationMessage != nil)
        spy.allow = true
        let topic = PhysicsLesson(id: "force_balance", title: "力のつり合い", lessonDescription: nil, initialPrompt: "")
        let tomorrow = try #require(Calendar.current.date(byAdding: .day, value: 1, to: Date()))
        let lesson = LessonData(id: UUID(), name: topic.title, progress: 0.2, isCompleted: false,
                                physicsLesson: topic, lastStudied: Date(), reviewLevel: 1, nextReviewDate: tomorrow)
        await settings.setNotificationsEnabled(true, lessons: [lesson])
        #expect(settings.notificationEnabled)
        #expect(spy.dailySchedules == 1)
        #expect(spy.reviewSchedules == 1)
        settings.appTheme = .dark
        settings.selectedTeacher = .logical
        let reopened = SettingsViewModel(reminderScheduler: spy, defaults: defaults)
        #expect(reopened.appTheme == .dark)
        #expect(reopened.selectedTeacher == .logical)
        spy.allow = false
        await settings.refreshNotifications(lessons: [lesson])
        #expect(!settings.notificationEnabled)
        #expect(spy.dailySchedules == 1)
        #expect(!defaults.bool(forKey: "teachclear.notifications.enabled"))
    }
}

extension TeachClearTests {
    @MainActor @Test func storeOpenFailureDoesNotFallbackAndExplicitRetryCanRecover() throws {
        var calls = 0
        let bootstrap = StoreBootstrap {
            calls += 1
            if calls == 1 { throw CocoaError(.fileReadCorruptFile) }
            return try StoreBootstrap.makeContainer(inMemory: true)
        }
        bootstrap.openIfNeeded()
        if case .failed = bootstrap.state {} else { Issue.record("Expected explicit failure") }
        #expect(calls == 1)
        bootstrap.openIfNeeded()
        #expect(calls == 1)
        bootstrap.retry()
        if case .ready(let container) = bootstrap.state {
            #expect(try container.mainContext.fetch(FetchDescriptor<LessonResult>()).isEmpty)
        } else { Issue.record("Expected successful explicit retry") }
        #expect(calls == 2)
        bootstrap.retry()
        #expect(calls == 2)
    }
}

@MainActor
private final class FailedReadPersistence: PersistenceServiceProtocol {
    func saveLessonResult(_ result: LessonResult) async throws { throw CocoaError(.fileReadCorruptFile) }
    func loadLessonResult(for lessonId: String) async throws -> LessonResult? { throw CocoaError(.fileReadCorruptFile) }
    func loadAllLessonResults() async throws -> [LessonResult] { throw CocoaError(.fileReadCorruptFile) }
    func saveCard(_ card: Card) async throws { throw CocoaError(.fileReadCorruptFile) }
    func loadCard(for cardId: UUID) async throws -> Card? { throw CocoaError(.fileReadCorruptFile) }
    func loadAllCards() async throws -> [Card] { throw CocoaError(.fileReadCorruptFile) }
}

extension TeachClearTests {
    @MainActor @Test func failedPracticeReadDoesNotStartWithEmptyProgress() async throws {
        let container = try StoreBootstrap.makeContainer(inMemory: true)
        let topic = PhysicsLesson(id: "force_balance", title: "力のつり合い", lessonDescription: nil, initialPrompt: "")
        do {
            _ = try await ChatViewModel(topic: topic, teacher: .friendly,
                                        persistenceService: FailedReadPersistence(), modelContext: container.mainContext)
            Issue.record("Expected failed read to stop lesson startup")
        } catch {
            #expect(error is CocoaError)
        }
        #expect(try container.mainContext.fetch(FetchDescriptor<LessonResult>()).isEmpty)
    }

    @MainActor @Test func persistenceRollsBackFailedWritesAndKeepsPreviousRecord() async throws {
        let container = try StoreBootstrap.makeContainer(inMemory: true)
        let context = container.mainContext
        let storage = SwiftDataPersistenceService(modelContext: context)
        let id = LessonIdentity.resultID(for: "force_balance")
        let now = Date()
        try await storage.saveLessonResult(LessonResult(id: id, correctAnswers: 2, totalQuestions: 3, lastAttempted: now))
        let failed = SwiftDataPersistenceService(modelContext: context, save: { throw CocoaError(.fileWriteOutOfSpace) })
        do {
            try await failed.saveLessonResult(LessonResult(id: id, correctAnswers: 8, totalQuestions: 9, lastAttempted: now.addingTimeInterval(1)))
            Issue.record("Expected save failure")
        } catch {
            #expect(error is CocoaError)
        }
        let preserved = try await storage.loadLessonResult(for: "force_balance")
        #expect(preserved?.totalQuestions == 3)
        #expect(preserved?.correctAnswers == 2)
        #expect(try context.fetch(FetchDescriptor<LessonResult>()).count == 1)
    }

    @MainActor @Test func newestDuplicateResultIsUsedWithoutDeletingLegacyRows() async throws {
        let container = try StoreBootstrap.makeContainer(inMemory: true)
        let context = container.mainContext
        let id = LessonIdentity.resultID(for: "force_balance")
        let now = Date()
        context.insert(LessonResult(id: id, correctAnswers: 1, totalQuestions: 2, lastAttempted: now))
        context.insert(LessonResult(id: id, correctAnswers: 3, totalQuestions: 4, lastAttempted: now.addingTimeInterval(1)))
        try context.save()
        let service = SwiftDataPersistenceService(modelContext: context)
        let latest = try await service.loadLessonResult(for: "force_balance")
        #expect(latest?.totalQuestions == 4)
        let topic = PhysicsLesson(id: "force_balance", title: "力のつり合い", lessonDescription: nil, initialPrompt: "")
        let recorded = try LearningAssessment(context: context).record(topic: topic, correct: true, now: now.addingTimeInterval(2))
        #expect(recorded.result.totalQuestions == 5)
        #expect(try context.fetch(FetchDescriptor<LessonResult>()).count == 2)
    }
}

extension TeachClearTests {
    @MainActor @Test func cardLearningReferencesPointToExistingLessonsAndStableIDs() async throws {
        let domains = try await JSONCurriculumDataLoader().loadCurriculum()
        let ids = Set(domains.flatMap(\.units).flatMap(\.lessons).map(\.id))
        let cardKeys = Set(CardService.catalog.map(\.key))
        #expect(CardLearningReference.isValid(topicIDs: ids, cardKeys: cardKeys))
        let ohm = try #require(CardService.catalog.first { $0.key == "ohm_law" })
        let reference = try #require(CardLearningReference.forCard(id: ohm.id))
        #expect(reference.topicIDs == ["ohms_law", "series_parallel"])
        #expect(reference.workedExample?.contains("2 A") == true)
        let archived = try #require(CardService.catalog.first { $0.key == "einstein" })
        #expect(CardLearningReference.forCard(id: archived.id) == nil)
        #expect(CardLearningReference.forCard(id: UUID()) == nil)
        #expect(!CardLearningReference.isValid(topicIDs: ids.subtracting(["ohms_law"]), cardKeys: cardKeys))
    }
}

extension TeachClearTests {
    @MainActor @Test func recordedMistakeRoutesToDifferentCurrentQuestion() async throws {
        let topic = PhysicsLesson(id: "force_composition", title: "力の合成・分解", lessonDescription: nil, initialPrompt: "")
        let exercises = try #require(OfflinePhysicsTutorService.questionBank[topic.id])
        let questions = exercises.map(\.question)
        let route = try #require(HistoryReviewRoute.make(topicID: topic.id, sourceQuestion: questions[0],
                                                        wasCorrect: false, questions: questions))
        #expect(route.topicID == topic.id)
        #expect(route.targetQuestion == questions[1])
        #expect(HistoryReviewRoute.make(topicID: topic.id, sourceQuestion: "retired", wasCorrect: false, questions: questions) == nil)
        #expect(HistoryReviewRoute.make(topicID: topic.id, sourceQuestion: questions[0], wasCorrect: true, questions: questions) == nil)
        #expect(HistoryReviewRoute.make(topicID: topic.id, sourceQuestion: questions[0], wasCorrect: false, questions: [questions[0]]) == nil)
        let container = try StoreBootstrap.makeContainer(inMemory: true)
        let model = try await ChatViewModel(topic: topic, teacher: .friendly,
            modelContext: container.mainContext, preferredQuestion: route.targetQuestion)
        model.startLesson()
        for _ in 0..<100 where model.messages.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        #expect(model.messages.first?.text.contains(questions[1]) == true)
        #expect(try container.mainContext.fetch(FetchDescriptor<PracticeAttempt>()).isEmpty)
    }
}

extension TeachClearTests {
    @Test func everyDistractorHasSpecificFeedbackAndEveryScalarRuleMatchesAnswer() throws {
        let exercises = OfflinePhysicsTutorService.questionBank.values.flatMap { $0 }
        #expect(exercises.count == 48)
        #expect(NumericPracticeRule.catalog.count == 25)
        for exercise in exercises {
            let wrong = Set(exercise.answers.indices.filter { $0 != exercise.correctIndex })
            #expect(Set(exercise.misconceptions.keys) == wrong)
            for index in wrong {
                let reason = try #require(exercise.misconceptions[index])
                #expect(!reason.isEmpty)
                #expect(exercise.feedback(for: exercise.answers[index])?.contains(reason) == true)
            }
            if let rule = NumericPracticeRule.catalog[exercise.question] {
                let parsed = try #require(rule.parse(exercise.answers[exercise.correctIndex]))
                #expect(rule.isCorrect(parsed))
                let alternate = try #require(rule.parse(String(rule.value) + " " + rule.unit))
                #expect(rule.isCorrect(alternate))
            }
        }
        let impulse = NumericPracticeRule(value: 8, unit: "N·s", tolerance: 0.001)
        #expect(impulse.parse("8 N*s")?.value == 8)
        let momentum = NumericPracticeRule(value: 6, unit: "kg·m/s", tolerance: 0.001)
        #expect(momentum.parse("6 kg*m/s")?.value == 6)
        let temperature = NumericPracticeRule(value: 40, unit: "℃", tolerance: 0.001)
        #expect(temperature.parse("40 °C")?.value == 40)
    }
}


extension TeachClearTests {
    @Test func forceDiagramUsesSignedResultantsAndSharedScale() throws {
        let composition = try #require(ForceDiagram.catalog["force_composition"]?.first)
        #expect(composition.resultant == 4)
        #expect(composition.scale == 6)
        #expect(composition.directionText(composition.first).contains("左向き"))
        #expect(composition.directionText(composition.resultant).contains("右向き"))
        let balance = try #require(ForceDiagram.catalog["force_balance"]?.first)
        #expect(balance.resultant == 0)
        #expect(balance.directionText(0) == "0 N（向きなし）")
        #expect(Set(ForceDiagram.catalog.keys).isSubset(of: Set(LessonGuide.catalog.keys)))
    }
}


extension TeachClearTests {
    @Test func notebookSearchIndexesOnlyKnownNonblankDrafts() throws {
        let suite = "teachclear.tests.notebook." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = NoteDraftStore(defaults: defaults)
        let force = PhysicsLesson(id: "force", title: "力の合成", lessonDescription: nil, initialPrompt: "")
        let wave = PhysicsLesson(id: "wave", title: "波の速さ", lessonDescription: nil, initialPrompt: "")
        let heat = PhysicsLesson(id: "heat", title: "熱", lessonDescription: nil, initialPrompt: "")
        store.save("３ N と５ Nの合力を考える", lessonID: force.id)
        store.save("波長と振動数", lessonID: wave.id)
        store.save("  \n ", lessonID: heat.id)
        store.save("旧単元のメモ", lessonID: "retired")
        let entries = NotebookEntry.entries(topics: [force, wave, heat, force], store: store)
        #expect(entries.map(\.id) == ["force", "wave"])
        #expect(NotebookEntry.search("力 3 n", entries: entries).map(\.id) == ["force"])
        #expect(NotebookEntry.search("振動数", entries: entries).map(\.id) == ["wave"])
        #expect(NotebookEntry.search("  ", entries: entries).count == 2)
        #expect(NotebookEntry.search("旧単元", entries: entries).isEmpty)
        #expect(store.load(lessonID: "retired") == "旧単元のメモ")
    }
}


extension TeachClearTests {
    @Test func reasoningPromptsCoverAllGuidesWithoutDuplicatingAssessmentStems() {
        #expect(Set(ReasoningPrompt.catalog.keys) == Set(LessonGuide.catalog.keys))
        for (id, prompt) in ReasoningPrompt.catalog {
            #expect(!prompt.situation.isEmpty)
            #expect(!prompt.explanation.isEmpty)
            #expect(prompt.checkpoints.count == 2)
            #expect(Set(prompt.checkpoints).count == 2)
            #expect(!(OfflinePhysicsTutorService.questionBank[id] ?? []).contains { $0.question == prompt.situation })
        }
    }
}


extension TeachClearTests {
    @MainActor @Test func pendingPracticeResumesOnlyUnansweredKnownQuestion() async throws {
        let suite = "teachclear.tests.pending." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let topic = PhysicsLesson(id: "force_composition", title: "力の合成", lessonDescription: nil, initialPrompt: "")
        let questions = try #require(OfflinePhysicsTutorService.questionBank[topic.id]).map(\.question)
        let store = PendingPracticeStore(defaults: defaults)
        let now = Date()
        store.mark(topicID: topic.id, question: questions[1], now: now)
        let reopened = PendingPracticeStore(defaults: defaults)
        #expect(reopened.resume(topicID: topic.id, questions: questions, attempts: []) == questions[1])
        let attempt = PracticeAttempt(topicID: topic.id, question: questions[1], selectedAnswer: "4 N", correctAnswer: "4 N", explanation: "", isCorrect: true, answeredAt: now)
        #expect(reopened.resume(topicID: topic.id, questions: questions, attempts: [attempt]) == nil)
        #expect(reopened.resume(topicID: topic.id, questions: [questions[0]], attempts: []) == nil)
        let container = try StoreBootstrap.makeContainer(inMemory: true)
        let model = try await ChatViewModel(topic: topic, teacher: .friendly,
            modelContext: container.mainContext, pendingStore: reopened)
        #expect(model.resumedPendingQuestion)
        model.startLesson()
        for _ in 0..<100 where model.messages.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        #expect(model.messages.first?.text.contains(questions[1]) == true)
        #expect(try container.mainContext.fetch(FetchDescriptor<PracticeAttempt>()).isEmpty)
        let explicit = try await ChatViewModel(topic: topic, teacher: .friendly,
            modelContext: container.mainContext, preferredQuestion: questions[2], pendingStore: reopened)
        #expect(!explicit.resumedPendingQuestion)
        explicit.startLesson()
        for _ in 0..<100 where explicit.messages.isEmpty { try await Task.sleep(for: .milliseconds(10)) }
        #expect(explicit.messages.first?.text.contains(questions[2]) == true)
        reopened.clear(topicID: topic.id, question: questions[1])
        #expect(reopened.resume(topicID: topic.id, questions: questions, attempts: []) == questions[2])
        reopened.clearAll()
        #expect(PendingPracticeStore(defaults: defaults).resume(topicID: topic.id, questions: questions, attempts: []) == nil)
    }
}


extension TeachClearTests {
    @Test func everyAuthoredFormulaHasPlainLanguageReading() {
        let formulaIDs = Set(LessonGuide.catalog.filter { $0.value.formula != nil }.keys)
        #expect(formulaIDs.count == 14)
        #expect(Set(LessonGuide.formulaReadings.keys) == formulaIDs)
        #expect(LessonGuide.formulaReadings.values.allSatisfy { !$0.isEmpty })
        #expect(LessonGuide.formulaReadings["series_parallel"]?.contains("逆数") == true)
        #expect(LessonGuide.formulaReadings["work_energy"]?.contains("二乗") == true)
        #expect(LessonGuide.formulaReadings["friction"]?.contains("以下") == true)
    }
}


extension TeachClearTests {
    @Test func weeklySummaryCountsActiveDaysAndRealGradedEvidenceOnly() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Asia/Tokyo"))
        let now = try #require(calendar.date(from: DateComponents(year: 2027, month: 1, day: 2, hour: 12)))
        let first = try #require(calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: now)))
        let evidence: [WeeklyPracticeSummary.Evidence] = [
            .init(date: first, topicID: "force", correct: true),
            .init(date: first.addingTimeInterval(60), topicID: "force", correct: false),
            .init(date: now, topicID: "wave", correct: true),
            .init(date: first.addingTimeInterval(-1), topicID: "too-old", correct: true),
            .init(date: now.addingTimeInterval(1), topicID: "future", correct: true)
        ]
        let week = WeeklyPracticeSummary.make(evidence: evidence, now: now, calendar: calendar)
        #expect(week.days.count == 7)
        #expect(week.answers == 3)
        #expect(week.correctAnswers == 2)
        #expect(week.activeDays == 2)
        #expect(week.topics == 2)
        #expect(week.accuracy == 2.0 / 3.0)
        let empty = WeeklyPracticeSummary.make(evidence: [], now: now, calendar: calendar)
        #expect(empty.answers == 0)
        #expect(empty.activeDays == 0)
        #expect(empty.accuracy == nil)
    }
}
