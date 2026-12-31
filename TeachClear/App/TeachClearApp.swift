
import SwiftUI
import SwiftData // Import SwiftData

@main
struct TeachClearApp: App {
    // Instantiate SettingsViewModel here to observe theme changes globally
    @StateObject private var settingsViewModel = SettingsViewModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settingsViewModel)
                // Apply the preferred color scheme based on user's setting
                .preferredColorScheme(settingsViewModel.appTheme.colorScheme)
        }
        .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self]) // Add modelContainer
    }
}
