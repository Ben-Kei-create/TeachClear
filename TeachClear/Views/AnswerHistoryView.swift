import SwiftUI
import SwiftData

struct AnswerHistoryView: View {
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        AnswerHistoryContent(modelContext: modelContext)
    }
}

struct AnswerHistoryContent: View {
    @StateObject private var viewModel: AnswerHistoryViewModel
    @State private var wrongOnly = false

    init(modelContext: ModelContext) {
        _viewModel = StateObject(wrappedValue: AnswerHistoryViewModel(modelContext: modelContext))
    }

    private var filteredAttempts: [PracticeAttempt] {
        viewModel.recentAttempts.filter { !wrongOnly || !$0.isCorrect }
    }

    var body: some View {
        List {
            if viewModel.isLoading {
                ProgressView("履歴を読み込み中...")
                    .frame(maxWidth: .infinity, alignment: .center)
            } else if let errorMessage = viewModel.errorMessage {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    Text("エラー: \(errorMessage)")
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                    Button("再試行") {
                        viewModel.loadAnswerHistory()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            } else if viewModel.lessonResults.isEmpty {
                VStack {
                    Image(systemName: "doc.text")
                        .font(.largeTitle)
                        .foregroundColor(.gray)
                    Text("まだ回答履歴がありません。")
                        .font(.headline)
                        .foregroundColor(.secondary)
                    Text("レッスンを開始しましょう！")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .center)
            } else {
                Text("単元別の集計（以前の回答も含みます）。この更新以降の確認問題は、直近100件の明細で振り返れます。自由入力の質問は保存しません。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                ForEach(viewModel.lessonResults) { result in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(viewModel.lessonName(for: result))
                            .font(.headline)
                        
                        HStack {
                            VStack(alignment: .leading) {
                                Text("正答率: \(String(format: "%.0f%%", result.score * 100))")
                                    .font(.subheadline)
                                Text("正解数: \(result.correctAnswers)/\(result.totalQuestions)")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .trailing) {
                                Text("最終挑戦日:")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                Text(result.lastAttempted, formatter: DateFormatter.shortDate)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        if let next = viewModel.nextReviewDate(for: result) {
                            Text("次回復習：\(next, formatter: DateFormatter.shortDate)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        // Progress bar for score visualization
                        ProgressView(value: result.score)
                            .tint(result.score >= 0.8 ? .green : result.score >= 0.6 ? .orange : .red)
                    }
                    .padding(.vertical, 4)
                }
                if !viewModel.recentAttempts.isEmpty {
                    Section("最近の確認問題（最大100件）") {
                        Toggle("誤答のみ", isOn: $wrongOnly)
                        if filteredAttempts.isEmpty {
                            Text("この条件の回答記録はありません。").foregroundStyle(.secondary)
                        }
                        ForEach(filteredAttempts) { attempt in
                            VStack(alignment: .leading, spacing: 8) {
                            DisclosureGroup {
                                Text("選んだ答え：\(attempt.selectedAnswer)")
                                Text("正解：\(attempt.correctAnswer)")
                                Text(attempt.explanation).font(.footnote)
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Label(attempt.isCorrect ? "正解" : "不正解",
                                          systemImage: attempt.isCorrect ? "checkmark.circle" : "xmark.circle")
                                    Text(viewModel.lessonName(for: attempt)).font(.caption)
                                    Text(attempt.question).font(.body)
                                    Text(attempt.answeredAt, formatter: DateFormatter.shortDate).font(.caption)
                                }
                            }
                            if let route = viewModel.reviewRoute(for: attempt),
                               let lesson = viewModel.lessonData(for: route) {
                                NavigationLink(destination: ChatView(lesson: lesson, preferredQuestion: route.targetQuestion)) {
                                    Label("同じ単元の別問題へ", systemImage: "arrow.clockwise")
                                }
                                .buttonStyle(.borderless)
                                .accessibilityIdentifier("history.review." + attempt.topicID)
                            }
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("回答履歴")
        .refreshable {
            viewModel.loadAnswerHistory()
        }
        .onAppear {
            viewModel.loadAnswerHistory()
        }
    }
}

extension DateFormatter {
    static var shortDate: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter
    }
}

struct AnswerHistoryView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            AnswerHistoryView()
        }
        .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self])
    }
}
