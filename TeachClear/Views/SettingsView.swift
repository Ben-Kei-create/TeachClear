import SwiftUI
import SwiftData

struct SettingsView: View {
    @EnvironmentObject private var viewModel: SettingsViewModel
    @Query private var lessons: [LessonData]

    var body: some View {
        Form {
            Section("学習設定") {
                Picker("先生を選択", selection: $viewModel.selectedTeacher) {
                    ForEach(Teacher.allCases, id: \.self) { teacher in
                        Text(teacher.rawValue).tag(teacher)
                    }
                }
                Text("端末内の練習では、先生の選択に関係なく同じ教材・採点を使用します。")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("通知設定") {
                Toggle("リマインダー通知", isOn: Binding(
                    get: { viewModel.notificationEnabled },
                    set: { enabled in Task { await viewModel.setNotificationsEnabled(enabled, lessons: lessons) } }
                ))
                .disabled(viewModel.isUpdatingNotifications)

                if viewModel.notificationEnabled {
                    DatePicker("通知時刻", selection: $viewModel.notificationTime, displayedComponents: .hourAndMinute)
                        .disabled(viewModel.isUpdatingNotifications)
                        .onChange(of: viewModel.notificationTime) { _, _ in
                            Task { await viewModel.refreshNotifications(lessons: lessons) }
                        }
                }
                if let message = viewModel.notificationMessage {
                    Text(message).font(.caption).foregroundStyle(.secondary)
                }
                Text("通知を使わなくてもホームの復習一覧から学習できます。")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("表示設定") {
                Picker("アプリのテーマ", selection: $viewModel.appTheme) {
                    ForEach(AppTheme.allCases, id: \.self) { theme in
                        Text(theme.rawValue).tag(theme)
                    }
                }.pickerStyle(.segmented)
            }
            Section("サポート") {
                NavigationLink("学習方法") {
                    List {
                        Text("ホームのおすすめ、またはカリキュラムから単元を選びます。")
                        Text("確認問題に正解すると記録が更新されます。復習日に再度取り組むと進捗が進みます。")
                        Text("最終復習は現行の全確認問題に最新回答で正解したとき完了します。")
                        Text("単元ごとの授業ノートを編集し、共有したい内容だけを選べます。")
                    }.navigationTitle("学習方法")
                }
                NavigationLink("アプリについて") {
                    List {
                        Text("TeachClear")
                        Text("端末内に収録された物理教材・確認問題・復習記録を利用する学習アプリです。")
                        Text("教材と採点は固定の内容です。外部AIに会話を送信しません。")
                    }.navigationTitle("アプリについて")
                }
            }
        }
        .task { await viewModel.refreshNotifications(lessons: lessons) }
    }
}

struct SettingsView_Previews: PreviewProvider {
    static var previews: some View {
        SettingsView()
            .environmentObject(SettingsViewModel())
            .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
