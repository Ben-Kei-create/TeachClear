import SwiftUI
import SwiftData

struct NotesView: View {
    @Environment(\.modelContext) private var modelContext
    @StateObject private var viewModel: NotesViewModel

    init(lesson: PhysicsLesson) {
        _viewModel = StateObject(wrappedValue: NotesViewModel(lesson: lesson))
    }

    var body: some View {
        List {
            Section("自分のメモ") {
                TextEditor(text: $viewModel.reflection)
                    .frame(minHeight: 120)
                    .accessibilityLabel("自分のメモ")
                Text("端末内に保存します。共有する場合は下のプレビューを確認してください。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("確認問題の記録を選択（任意）") {
                if let error = viewModel.errorMessage {
                    Text(error).foregroundStyle(.secondary)
                    Button("再試行") { viewModel.loadAttempts(from: modelContext) }
                } else if viewModel.attempts.isEmpty {
                    Text("この単元の個別回答記録はまだありません。")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(viewModel.attempts) { attempt in
                        Button {
                            viewModel.toggleSelection(attempt.id)
                        } label: {
                            HStack {
                                Image(systemName: viewModel.selectedIDs.contains(attempt.id) ? "checkmark.circle.fill" : "circle")
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(attempt.question)
                                    Text(attempt.isCorrect ? "正解" : "不正解")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .frame(minHeight: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(viewModel.selectedIDs.contains(attempt.id) ? [.isSelected] : [])
                    }
                }
                Text("選んだ記録のみを含めます。自由入力の会話は共有しません。")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("共有内容のプレビュー") {
                Text(viewModel.summaryText)
                    .textSelection(.enabled)
                ShareLink(item: viewModel.summaryText) {
                    Label("ノートを共有", systemImage: "square.and.arrow.up")
                }
            }
        }
        .navigationTitle("授業ノート")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { viewModel.loadAttempts(from: modelContext) }
        .onChange(of: viewModel.reflection) { _, _ in viewModel.saveReflection() }
    }
}

struct NotesView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView { NotesView(lesson: MockData.initialLessons[0].physicsLesson) }
            .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
