import Foundation

/// Latest recorded outcomes for currently bundled questions, independent of the spaced-review score.
struct QuestionCoverage: Equatable {
    let total: Int
    let attempted: Int
    let correct: Int

    static func measure(questions: Set<String>, attempts: [PracticeAttempt]) -> Self {
        var latest: [String: PracticeAttempt] = [:]
        for attempt in attempts where questions.contains(attempt.question) {
            if let previous = latest[attempt.question], previous.answeredAt >= attempt.answeredAt { continue }
            latest[attempt.question] = attempt
        }
        return Self(total: questions.count, attempted: latest.count,
                    correct: latest.values.filter(\.isCorrect).count)
    }
}
