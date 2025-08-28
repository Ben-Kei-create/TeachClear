
import SwiftUI

struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()

    var body: some View {
        Form {
            Section(header: Text("学習設定")) {
                Picker("先生を選択", selection: $viewModel.selectedTeacher) {
                    ForEach(Teacher.allCases, id: \.self) { teacher in
                        Text(teacher.rawValue).tag(teacher)
                    }
                }
            }

            Section(header: Text("通知設定")) {
                Toggle("リマインダー通知", isOn: $viewModel.notificationEnabled)
                    .onChange(of: viewModel.notificationEnabled) { _ in
                        viewModel.onNotificationToggleChanged()
                    }
                
                if viewModel.notificationEnabled {
                    DatePicker("通知時刻", selection: $viewModel.notificationTime, displayedComponents: .hourAndMinute)
                }
            }
            
            // New Section for App Theme
            Section(header: Text("表示設定")) {
                Picker("アプリのテーマ", selection: $viewModel.appTheme) {
                    ForEach(AppTheme.allCases, id: \.self) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }
                .pickerStyle(.segmented)
            }
            
            Section(header: Text("データ管理")) {
                Button("学習履歴をエクスポート") {
                    // Export action
                }
            }
            
            Section(header: Text("サポート")) {
                Button("ヘルプ") {
                    // Help action
                }
                Button("アプリについて") {
                    // About action
                }
            }
        }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
    }
}
