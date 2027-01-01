
import SwiftUI
import SwiftData // Import SwiftData

@main
struct TeachClearApp: App {
    // Instantiate SettingsViewModel here to observe theme changes globally
    @StateObject private var settingsViewModel = SettingsViewModel()

    private var usesInMemoryStore: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("--teachclear-ui-test")
        #else
        false
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settingsViewModel)
                // Apply the preferred color scheme based on user's setting
                .preferredColorScheme(settingsViewModel.appTheme.colorScheme)
        }
        .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: usesInMemoryStore) // Add modelContainer
    }
}
