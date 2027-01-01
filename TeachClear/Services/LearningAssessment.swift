import Foundation
import SwiftData

/// Progress is earned on first practice and each scheduled review, never by tapping a button.
struct AssessmentSchedule {
    let level: Int
    let progress: Float
    let completed: Bool
    let nextReview: Date?

    static func afterAnswer(correct: Bool, level: Int, due: Date?, now: Date,
                            calendar: Calendar = .current, canComplete: Bool = true) -> Self {
        let current = max(0, min(5, level))
        let today = calendar.startOfDay(for: now)
        let newLevel: Int
        let next: Date?
        if !correct {
            newLevel = 0
            next = calendar.date(byAdding: .day, value: 1, to: today)
        } else if current == 5 {
            newLevel = 5
            next = nil
        } else if let due, calendar.startOfDay(for: due) > today {
            newLevel = current
            next = due
        } else if current == 4 && !canComplete {
            // The final review remains available today until every current question has a correct latest outcome.
            newLevel = 4
            next = today
        } else {
            newLevel = current + 1
            let intervals = [1, 3, 7, 14]
            next = newLevel == 5 ? nil : calendar.date(byAdding: .day, value: intervals[newLevel - 1], to: today)
        }
        return Self(level: newLevel, progress: Float(newLevel) / 5, completed: newLevel == 5, nextReview: next)
    }
}

@MainActor
struct LearningAssessment {
    let context: ModelContext

    /// Most recent still-incorrect question, ignoring any question since answered correctly.
    static func preferredQuestion(from attempts: [PracticeAttempt], validQuestions: Set<String>) -> String? {
        var seen = Set<String>()
        for attempt in attempts.sorted(by: { $0.answeredAt > $1.answeredAt }) {
            guard validQuestions.contains(attempt.question), seen.insert(attempt.question).inserted else { continue }
            if !attempt.isCorrect { return attempt.question }
        }
        return nil
    }

    static func startingQuestionIndex(questions: [String], attempts: [PracticeAttempt], fallback: Int) -> Int {
        guard !questions.isEmpty else { return 0 }
        if let wrong = preferredQuestion(from: attempts, validQuestions: Set(questions)),
           let index = questions.firstIndex(of: wrong) { return index }
        let seen = Set(attempts.map(\.question))
        return questions.firstIndex(where: { !seen.contains($0) }) ?? max(0, fallback) % questions.count
    }

    /// Counts a graded answer and updates the review schedule in the same save.
    @discardableResult
    func record(topic: PhysicsLesson, correct: Bool, selection: PracticeSelection? = nil,
                now: Date = Date(), calendar: Calendar = .current) throws -> (result: LessonResult, lesson: LessonData, needsCoverage: Bool) {
        let id = LessonIdentity.resultID(for: topic.id)
        let descriptor = FetchDescriptor<LessonResult>(predicate: #Predicate { $0.id == id })
        let storedResult = try context.fetch(descriptor).max(by: { $0.lastAttempted < $1.lastAttempted })
        let storedLesson = try context.fetch(FetchDescriptor<LessonData>()).filter { $0.physicsLesson.id == topic.id }
            .max(by: { ($0.lastStudied ?? .distantPast) < ($1.lastStudied ?? .distantPast) })
        let attempt = selection.map {
            PracticeAttempt(topicID: topic.id, question: $0.question, selectedAnswer: $0.selectedAnswer,
                            correctAnswer: $0.correctAnswer, explanation: $0.explanation, isCorrect: correct, answeredAt: now)
        }
        let level = storedLesson?.reviewLevel ?? 0
        let currentQuestions = Set((OfflinePhysicsTutorService.questionBank[topic.id] ?? []).map(\.question))
        var canComplete = true
        if correct && level == 4 && !currentQuestions.isEmpty {
            let topicID = topic.id
            let previousAttempts = try context.fetch(FetchDescriptor<PracticeAttempt>(
                predicate: #Predicate { $0.topicID == topicID }))
            let evidence = (attempt.map { [$0] } ?? []) + previousAttempts
            canComplete = QuestionCoverage.measure(questions: currentQuestions, attempts: evidence).correct == currentQuestions.count
        }
        let result: LessonResult
        if let existing = storedResult {
            result = existing
        } else {
            result = LessonResult(id: id, correctAnswers: 0, totalQuestions: 0, lastAttempted: now)
            context.insert(result)
        }
        let lesson: LessonData
        if let existing = storedLesson {
            lesson = existing
        } else {
            lesson = LessonData(id: id, name: topic.title, progress: 0, isCompleted: false,
                                physicsLesson: topic, lastStudied: nil, reviewLevel: 0, nextReviewDate: nil)
            context.insert(lesson)
        }
        let schedule = AssessmentSchedule.afterAnswer(correct: correct, level: lesson.reviewLevel,
                                                       due: lesson.nextReviewDate, now: now, calendar: calendar, canComplete: canComplete)
        result.totalQuestions += 1
        if correct { result.correctAnswers += 1 }
        result.lastAttempted = now
        lesson.lastStudied = now
        lesson.reviewLevel = schedule.level
        lesson.progress = schedule.progress
        lesson.isCompleted = schedule.completed
        lesson.nextReviewDate = schedule.nextReview
        if let attempt { context.insert(attempt) }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return (result, lesson, !canComplete && schedule.level == 4 &&
                schedule.nextReview == calendar.startOfDay(for: now))
    }
}
