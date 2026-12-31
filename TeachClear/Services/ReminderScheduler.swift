import Foundation

protocol ReminderScheduler {
    func requestAuthorization() async throws -> Bool
    func isAuthorized() async -> Bool
    func scheduleDailyReminder(at components: DateComponents)
    func scheduleReviewReminder(for lesson: LessonData, at date: Date)
    func cancelReminder(identifier: String)
    func cancelAll()
}

/// Calendar-based, future-only review date. Overdue work remains visible on Home.
enum ReviewReminderDate {
    static func next(due: Date, hour: Int, minute: Int, now: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
        let day = calendar.startOfDay(for: due)
        guard day >= calendar.startOfDay(for: now),
              let date = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day),
              calendar.isDate(date, inSameDayAs: day), date > now else { return nil }
        return date
    }
}
