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

/// Local search of actual saved reflections, not generated notes or chat transcripts.
struct NotebookIndexView: View {
    @StateObject private var curriculum = CurriculumViewModel()
    @State private var query = ""
    @State private var entries: [NotebookEntry] = []

    var body: some View {
        List {
            if curriculum.isLoading {
                ProgressView("単元を読み込み中...")
            } else if let error = curriculum.errorMessage {
                Text(error).foregroundStyle(.secondary)
                Button("再試行") { curriculum.loadCurriculum() }
            } else if entries.isEmpty {
                Text("保存したメモはまだありません。各単元の授業ノートからメモを作成できます。")
                    .accessibilityIdentifier("notebook.empty")
                NavigationLink("単元を探す", destination: CurriculumView())
            } else {
                let matches = NotebookEntry.search(query, entries: entries)
                if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    Section("\(matches.count) 件のメモ") {
                        ForEach(matches) { entry in
                            NavigationLink(destination: NotesView(lesson: entry.lesson)) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(entry.lesson.title).font(.headline)
                                    Text(entry.reflection).font(.subheadline)
                                        .foregroundStyle(.secondary).lineLimit(3)
                                }
                            }
                        }
                    }
                }
            }
            Section {
                Text("現在の教材にある単元の保存済みメモを端末内で検索します。自由入力の会話は含めません。")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("保存したノート")
        .searchable(text: $query, prompt: "単元名・メモの内容を検索")
        .onAppear {
            reloadEntries()
            if curriculum.domains.isEmpty { curriculum.loadCurriculum() }
        }
        .onChange(of: curriculum.domains.flatMap(\.units).flatMap(\.lessons)) { _, _ in
            reloadEntries()
        }
    }

    private func reloadEntries() {
        let topics = curriculum.domains.flatMap(\.units).flatMap(\.lessons)
        entries = NotebookEntry.entries(topics: topics, store: NoteDraftStore())
    }
}

struct NotesView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView { NotesView(lesson: MockData.initialLessons[0].physicsLesson) }
            .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
