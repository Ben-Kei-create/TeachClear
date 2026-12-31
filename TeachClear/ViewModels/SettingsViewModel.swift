import Foundation
import Combine
import SwiftUI

enum AppTheme: String, CaseIterable {
    case system = "システム"
    case light = "ライト"
    case dark = "ダーク"

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }
}

@MainActor
class SettingsViewModel: ObservableObject {
    @Published var selectedTeacher: Teacher { didSet { defaults.set(selectedTeacher.rawValue, forKey: "teachclear.selectedTeacher") } }
    @Published var appTheme: AppTheme { didSet { defaults.set(appTheme.rawValue, forKey: "teachclear.appTheme") } }
    @Published private(set) var notificationEnabled: Bool
    @Published var notificationTime: Date {
        didSet {
            let components = Calendar.current.dateComponents([.hour, .minute], from: notificationTime)
            defaults.set(components.hour ?? 19, forKey: "teachclear.notifications.hour")
            defaults.set(components.minute ?? 0, forKey: "teachclear.notifications.minute")
        }
    }
    @Published private(set) var isUpdatingNotifications = false
    @Published private(set) var notificationMessage: String?

    private let defaults: UserDefaults
    private let reminderScheduler: ReminderScheduler

    init(reminderScheduler: ReminderScheduler = ReminderSchedulerImpl(), defaults: UserDefaults = .standard) {
        self.reminderScheduler = reminderScheduler
        self.defaults = defaults
        selectedTeacher = Teacher(rawValue: defaults.string(forKey: "teachclear.selectedTeacher") ?? "") ?? .friendly
        appTheme = AppTheme(rawValue: defaults.string(forKey: "teachclear.appTheme") ?? "") ?? .system
        notificationEnabled = defaults.bool(forKey: "teachclear.notifications.enabled")
        let hour = defaults.object(forKey: "teachclear.notifications.hour") as? Int ?? 19
        let minute = defaults.object(forKey: "teachclear.notifications.minute") as? Int ?? 0
        notificationTime = Calendar.current.date(bySettingHour: max(0, min(23, hour)), minute: max(0, min(59, minute)),
                                                  second: 0, of: Date()) ?? Date()
    }

    private func storeNotificationEnabled(_ enabled: Bool) {
        notificationEnabled = enabled
        defaults.set(enabled, forKey: "teachclear.notifications.enabled")
    }

    /// Permission is requested only after an explicit toggle on; never silently on launch.
    func setNotificationsEnabled(_ enabled: Bool, lessons: [LessonData]) async {
        guard !isUpdatingNotifications else { return }
        isUpdatingNotifications = true
        defer { isUpdatingNotifications = false }
        notificationMessage = nil
        if !enabled {
            storeNotificationEnabled(false)
            reminderScheduler.cancelAll()
            return
        }
        do {
            let allowed = try await reminderScheduler.requestAuthorization()
            guard allowed else {
                storeNotificationEnabled(false)
                reminderScheduler.cancelAll()
                notificationMessage = "通知が許可されていません。端末の設定で許可できます。復習一覧は通知なしでも使えます。"
                return
            }
            storeNotificationEnabled(true)
            schedule(lessons: lessons)
        } catch {
            storeNotificationEnabled(false)
            reminderScheduler.cancelAll()
            notificationMessage = "通知の設定を確認できませんでした。再度お試しください。"
        }
    }

    /// Reconcile saved preferences with actual system status on return to Settings or on time changes.
    func refreshNotifications(lessons: [LessonData]) async {
        guard notificationEnabled, !isUpdatingNotifications else { return }
        isUpdatingNotifications = true
        defer { isUpdatingNotifications = false }
        guard await reminderScheduler.isAuthorized() else {
            storeNotificationEnabled(false)
            reminderScheduler.cancelAll()
            notificationMessage = "端末で通知が許可されていません。復習一覧は利用できます。"
            return
        }
        schedule(lessons: lessons)
    }

    private func schedule(lessons: [LessonData]) {
        reminderScheduler.cancelAll()
        let calendar = Calendar.current
        let components = calendar.dateComponents([.hour, .minute], from: notificationTime)
        reminderScheduler.scheduleDailyReminder(at: components)
        for lesson in lessons where !lesson.isCompleted {
            guard let due = lesson.nextReviewDate, let hour = components.hour, let minute = components.minute,
                  let date = ReviewReminderDate.next(due: due, hour: hour, minute: minute) else { continue }
            reminderScheduler.scheduleReviewReminder(for: lesson, at: date)
        }
        notificationMessage = "通知を許可しています。配信は端末の設定に従います。"
    }
}
