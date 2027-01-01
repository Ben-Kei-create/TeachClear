import Foundation

/// A recorded mistake can lead to a different authored exercise in the same topic.
/// No generated or unrelated questions, and retired source questions are not retried.
struct HistoryReviewRoute: Equatable {
    let topicID: String
    let targetQuestion: String

    static func make(topicID: String, sourceQuestion: String, wasCorrect: Bool,
                     questions: [String]) -> Self? {
        guard !wasCorrect, questions.count > 1,
              let index = questions.firstIndex(of: sourceQuestion) else { return nil }
        let target = questions[(index + 1) % questions.count]
        guard target != sourceQuestion else { return nil }
        return Self(topicID: topicID, targetQuestion: target)
    }
}
