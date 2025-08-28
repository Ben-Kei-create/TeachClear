
import Foundation
import Combine
import SwiftUI

// Define AppTheme enum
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
    // MARK: - AppStorage Properties
    @AppStorage("teachclear.selectedTeacher") private var selectedTeacherRawValue: String = Teacher.friendly.rawValue
    @AppStorage("teachclear.notifications.enabled") var notificationEnabled: Bool = false {
        didSet {
            updateNotificationSchedule()
        }
    }
    @AppStorage("teachclear.notifications.hour") private var notificationHour: Int = 19
    @AppStorage("teachclear.notifications.minute") private var notificationMinute: Int = 0
    @AppStorage("teachclear.appTheme") private var appThemeRawValue: String = AppTheme.system.rawValue // New AppStorage property

    // MARK: - Published Properties
    @Published var selectedTeacher: Teacher = .friendly
    @Published var notificationTime: Date = Date()
    @Published var appTheme: AppTheme = .system // New Published property

    // MARK: - Private Properties
    private var cancellables = Set<AnyCancellable>()
    private let reminderScheduler: ReminderScheduler

    // MARK: - Initializer
    init(reminderScheduler: ReminderScheduler = ReminderSchedulerImpl()) {
        self.reminderScheduler = reminderScheduler
        
        // Initialize published properties from AppStorage
        selectedTeacher = Teacher(rawValue: selectedTeacherRawValue) ?? .friendly
        appTheme = AppTheme(rawValue: appThemeRawValue) ?? .system // Initialize appTheme
        
        var components = DateComponents()
        components.hour = notificationHour
        components.minute = notificationMinute
        notificationTime = Calendar.current.date(from: components) ?? Date()

        // Sink changes from publishers back to AppStorage
        $selectedTeacher
            .dropFirst() // Avoid running on init
            .map { $0.rawValue }
            .sink { [weak self] rawValue in
                self?.selectedTeacherRawValue = rawValue
            }
            .store(in: &cancellables)

        $notificationTime
            .dropFirst() // Avoid running on init
            .sink { [weak self] date in
                let components = Calendar.current.dateComponents([.hour, .minute], from: date)
                self?.notificationHour = components.hour ?? 19
                self?.notificationMinute = components.minute ?? 0
                self?.updateNotificationSchedule()
            }
            .store(in: &cancellables)
        
        // New sink for appTheme
        $appTheme
            .dropFirst() // Avoid running on init
            .map { $0.rawValue }
            .sink { [weak self] rawValue in
                self?.appThemeRawValue = rawValue
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Public Methods
    func onNotificationToggleChanged() {
        Task {
            if notificationEnabled {
                try? await reminderScheduler.requestAuthorization()
                updateNotificationSchedule()
            } else {
                reminderScheduler.cancelAll()
            }
        }
    }

    // MARK: - Private Methods
    private func updateNotificationSchedule() {
        guard notificationEnabled else {
            reminderScheduler.cancelAll()
            return
        }
        
        var components = DateComponents()
        components.hour = notificationHour
        components.minute = notificationMinute
        reminderScheduler.scheduleDailyReminder(at: components)
    }
}
