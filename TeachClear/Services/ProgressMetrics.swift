import Foundation

/// Aggregate historical attempts and current scheduled-review status are deliberately separate.
struct ProgressMetrics: Equatable {
    let totalLessons: Int
    let attemptedLessons: Int
    let completedLessons: Int
    let totalAnswers: Int
    let correctAnswers: Int

    var completion: Float { totalLessons > 0 ? Float(completedLessons) / Float(totalLessons) : 0 }
    var accuracy: Float? { totalAnswers > 0 ? Float(correctAnswers) / Float(totalAnswers) : nil }

    struct Evidence {
        let topicID: String
        let completed: Bool
        let totalAnswers: Int
        let correctAnswers: Int
    }

    static func summarize(topicIDs: [String], evidence: [Evidence]) -> Self {
        let ids = Set(topicIDs)
        let byID = Dictionary(evidence.map { ($0.topicID, $0) }, uniquingKeysWith: { first, _ in first })
        let rows = ids.compactMap { byID[$0] }
        return Self(totalLessons: ids.count,
                    attemptedLessons: rows.filter { $0.totalAnswers > 0 }.count,
                    completedLessons: rows.filter(\.completed).count,
                    totalAnswers: rows.reduce(0) { $0 + max(0, $1.totalAnswers) },
                    correctAnswers: rows.reduce(0) { $0 + min(max(0, $1.correctAnswers), max(0, $1.totalAnswers)) })
    }
}
