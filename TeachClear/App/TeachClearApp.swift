import SwiftUI
import SwiftData

@main
struct TeachClearApp: App {
    @StateObject private var settingsViewModel = SettingsViewModel()
    @StateObject private var storage = StoreBootstrap()

    var body: some Scene {
        WindowGroup {
            Group {
                switch storage.state {
                case .loading:
                    ProgressView("学習データを読み込み中...")
                case .ready(let container):
                    ContentView()
                        .environmentObject(settingsViewModel)
                        .modelContainer(container)
                case .failed:
                    StoreRecoveryView(onRetry: { storage.retry() })
                }
            }
            .preferredColorScheme(settingsViewModel.appTheme.colorScheme)
            .task { storage.openIfNeeded() }
        }
    }
}

struct StoreRecoveryView: View {
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: "exclamationmark.triangle")
                .font(.largeTitle).foregroundStyle(.orange)
                .accessibilityHidden(true)
            Text("学習データを開けません")
                .font(.title.bold())
                .accessibilityIdentifier("storage.failure")
            Text("保存データを削除せず、読み込みを停止しました。")
            Text("端末の空き容量を確認してから再試行してください。問題が続く場合はアプリを削除せず、サポートへご相談ください。")
                .foregroundStyle(.secondary)
            Button(action: onRetry) {
                Label("再試行", systemImage: "arrow.clockwise")
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("storage.retry")
        }
        .padding(24)
    }
}
