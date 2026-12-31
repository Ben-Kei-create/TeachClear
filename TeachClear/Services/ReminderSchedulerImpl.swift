
import Foundation
import UserNotifications

class ReminderSchedulerImpl: ReminderScheduler {
    private let notificationCenter = UNUserNotificationCenter.current()

    func requestAuthorization() async throws -> Bool {
        return try await notificationCenter.requestAuthorization(options: [.alert, .badge, .sound])
    }

    func isAuthorized() async -> Bool {
        let settings = await notificationCenter.notificationSettings()
        return settings.authorizationStatus == .authorized ||
            settings.authorizationStatus == .provisional || settings.authorizationStatus == .ephemeral
    }

    func scheduleDailyReminder(at components: DateComponents) {
        let content = UNMutableNotificationContent()
        content.title = "TeachClear"
        content.body = "今日の学習を始めましょう！"
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
        let request = UNNotificationRequest(identifier: "teachclear.daily.reminder", content: content, trigger: trigger)
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule daily reminder: \(error.localizedDescription)")
            }
        }
    }

    func scheduleReviewReminder(for lesson: LessonData, at date: Date) {
        let content = UNMutableNotificationContent()
        content.title = "復習の時間です"
        content.body = "「\(lesson.name)」を復習して知識を定着させましょう！"
        content.sound = .default
        
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let identifier = "teachclear.review.\(lesson.id)"
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        notificationCenter.add(request) { error in
            if let error = error {
                print("Failed to schedule review reminder for \(lesson.name): \(error.localizedDescription)")
            }
        }
    }

    func cancelReminder(identifier: String) {
        notificationCenter.removePendingNotificationRequests(withIdentifiers: [identifier])
    }

    func cancelAll() {
        notificationCenter.removeAllPendingNotificationRequests()
    }
}
