import Foundation
import SwiftData

/// A graded selection from bundled content, not a free-text chat transcript.
/// Additive model: existing LessonResult aggregates remain the historical source of truth.
@Model
final class PracticeAttempt: Identifiable {
    var id: UUID
    var topicID: String
    var question: String
    var selectedAnswer: String
    var correctAnswer: String
    var explanation: String
    var isCorrect: Bool
    var answeredAt: Date

    init(topicID: String, question: String, selectedAnswer: String, correctAnswer: String,
         explanation: String, isCorrect: Bool, answeredAt: Date) {
        id = UUID()
        self.topicID = topicID
        self.question = question
        self.selectedAnswer = selectedAnswer
        self.correctAnswer = correctAnswer
        self.explanation = explanation
        self.isCorrect = isCorrect
        self.answeredAt = answeredAt
    }
}

struct PracticeSelection {
    let question: String
    let selectedAnswer: String
    let correctAnswer: String
    let explanation: String

    var isCorrect: Bool { selectedAnswer == correctAnswer }
}
