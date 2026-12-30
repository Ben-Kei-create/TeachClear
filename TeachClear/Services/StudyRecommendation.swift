import Foundation

/// A transparent next-step heuristic, not a mastery diagnosis or a mandatory lock.
struct StudyRecommendation: Equatable {
    enum Reason: Equatable {
        case dueReview, firstPractice, reinforce
    }
    let topicID: String
    let reason: Reason

    struct Evidence {
        let topicID: String
        let totalQuestions: Int
        let correctAnswers: Int
        let reviewDue: Bool
        let completed: Bool

        var accuracy: Double? {
            totalQuestions > 0 ? Double(correctAnswers) / Double(totalQuestions) : nil
        }
    }

    static func choose(_ orderedIDs: [String], guides: [String: LessonGuide],
                       evidence: [Evidence]) -> Self? {
        let byID = Dictionary(evidence.map { ($0.topicID, $0) }, uniquingKeysWith: { first, _ in first })
        let due = orderedIDs.filter { byID[$0]?.reviewDue == true }.sorted { a, b in
            let first = byID[a]?.accuracy ?? -1
            let second = byID[b]?.accuracy ?? -1
            return first == second ? a < b : first < second
        }
        if let id = due.first { return Self(topicID: id, reason: .dueReview) }

        // For an introductory recommendation, a prerequisite needs at least one correct answer.
        // Learners remain free to open any lesson; this is intentionally not a mastery threshold.
        if let id = orderedIDs.first(where: { id in
            (byID[id]?.totalQuestions ?? 0) == 0 &&
            (guides[id]?.prerequisites ?? []).allSatisfy { (byID[$0]?.correctAnswers ?? 0) > 0 }
        }) { return Self(topicID: id, reason: .firstPractice) }

        let weak = orderedIDs.filter {
            guard let evidence = byID[$0], !evidence.completed,
                  let accuracy = evidence.accuracy else { return false }
            return accuracy < 1
        }.sorted { a, b in
            let first = byID[a]?.accuracy ?? 1
            let second = byID[b]?.accuracy ?? 1
            return first == second ? a < b : first < second
        }
        if let id = weak.first { return Self(topicID: id, reason: .reinforce) }
        return nil
    }
}

/// Seven calendar days of explicitly recorded graded answers; legacy aggregates cannot establish dates.
struct DailyPracticeCount: Identifiable, Equatable {
    let day: Date
    let attempts: Int
    var id: Date { day }

    static func recentWeek(dates: [Date], now: Date = Date(), calendar: Calendar = .current) -> [Self] {
        let today = calendar.startOfDay(for: now)
        let valid = dates.filter { $0 <= now }
        let counts = Dictionary(grouping: valid, by: { calendar.startOfDay(for: $0) }).mapValues(\.count)
        return (0...6).reversed().compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            return Self(day: date, attempts: counts[date] ?? 0)
        }
    }
}
