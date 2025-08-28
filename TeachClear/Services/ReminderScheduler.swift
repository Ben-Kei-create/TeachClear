
import Foundation

protocol ReminderScheduler {
    func requestAuthorization() async throws
    func scheduleDailyReminder(at components: DateComponents)
    func scheduleReviewReminder(for lesson: LessonData, at date: Date)
    func cancelReminder(identifier: String)
    func cancelAll()
}
