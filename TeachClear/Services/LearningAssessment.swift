import Foundation
import SwiftData

/// Progress is earned on first practice and each scheduled review, never by tapping a button.
struct AssessmentSchedule {
    let level: Int
    let progress: Float
    let completed: Bool
    let nextReview: Date?

    static func afterAnswer(correct: Bool, level: Int, due: Date?, now: Date,
                            calendar: Calendar = .current) -> Self {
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

    /// Counts a graded answer and updates the review schedule in the same save.
    @discardableResult
    func record(topic: PhysicsLesson, correct: Bool, selection: PracticeSelection? = nil,
                now: Date = Date(), calendar: Calendar = .current) throws -> (result: LessonResult, lesson: LessonData) {
        let id = LessonIdentity.resultID(for: topic.id)
        let descriptor = FetchDescriptor<LessonResult>(predicate: #Predicate { $0.id == id })
        let storedResult = try context.fetch(descriptor).first
        let storedLesson = try context.fetch(FetchDescriptor<LessonData>()).first(where: { $0.physicsLesson.id == topic.id })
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
                                                       due: lesson.nextReviewDate, now: now, calendar: calendar)
        result.totalQuestions += 1
        if correct { result.correctAnswers += 1 }
        result.lastAttempted = now
        lesson.lastStudied = now
        lesson.reviewLevel = schedule.level
        lesson.progress = schedule.progress
        lesson.isCompleted = schedule.completed
        lesson.nextReviewDate = schedule.nextReview
        if let selection {
            context.insert(PracticeAttempt(topicID: topic.id, question: selection.question,
                                           selectedAnswer: selection.selectedAnswer, correctAnswer: selection.correctAnswer,
                                           explanation: selection.explanation, isCorrect: correct, answeredAt: now))
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return (result, lesson)
    }
}
