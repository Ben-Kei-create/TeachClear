
import Foundation

protocol ReviewAlgorithm {
    func nextReviewDate(for currentLevel: Int) -> Date
}

struct SpacedRepetitionAlgorithm: ReviewAlgorithm {
    // Intervals in days: 1, 3, 7, 14, 30, 60
    private let intervals: [Int] = [1, 3, 7, 14, 30, 60]

    func nextReviewDate(for currentLevel: Int) -> Date {
        let nextLevel = max(0, min(currentLevel, intervals.count - 1))
        let daysToAdd = intervals[nextLevel]
        // Return the date for the start of the day
        return Calendar.current.startOfDay(for: Calendar.current.date(byAdding: .day, value: daysToAdd, to: Date())!)
    }
}
