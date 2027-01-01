import SwiftUI
import SwiftData

struct ProgressSummaryView: View {
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ProgressSummaryContent(modelContext: modelContext)
    }
}

struct ProgressSummaryContent: View {
    @StateObject private var viewModel: ProgressViewModel
    @State private var selectedDomain: String? = nil
    @State private var selectedFilter: FilterType = .all

    init(modelContext: ModelContext) {
        _viewModel = StateObject(wrappedValue: ProgressViewModel(modelContext: modelContext))
    }

    enum FilterType: String, CaseIterable {
        case all = "全単元"
        case unattempted = "未回答"
        case inProgress = "復習途中"
        case due = "復習対象"
        case completed = "復習完了"
    }

    var filteredLessons: [LessonSummary] {
        viewModel.lessonSummaries.filter { summary in
            guard selectedDomain == nil || summary.domainID == selectedDomain else { return false }
            switch selectedFilter {
            case .all: return true
            case .unattempted: return summary.correctnessScore == nil
            case .inProgress: return !summary.completed && summary.correctnessScore != nil
            case .due: return summary.reviewDue
            case .completed: return summary.completed
            }
        }
    }

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("データを読み込み中...")
            } else if let error = viewModel.errorMessage {
                VStack {
                    Text(error).foregroundStyle(.red)
                    Button("再試行") { viewModel.reload() }.buttonStyle(.borderedProminent)
                }
                .padding()
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        metricsCard(name: "全体の学習記録", metrics: viewModel.overall)
                        Text("復習完了率は予定された復習の到達度、正答率はこれまでの回答全体の成績です。単元の習熟度を保証するものではありません。")
                            .font(.caption).foregroundStyle(.secondary)
                        NavigationLink(destination: AnswerHistoryView()) {
                            Label("回答履歴を見る", systemImage: "list.bullet.rectangle.portrait")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }.buttonStyle(.bordered)
                            .accessibilityIdentifier("progress.history.open")
                        Text("分野別").font(.headline)
                        ForEach(viewModel.domainSummaries) { domain in
                            Button {
                                selectedDomain = domain.id
                                selectedFilter = .all
                            } label: {
                                metricsCard(name: domain.name, metrics: domain.metrics, icon: domain.iconName)
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("この分野の単元を絞り込み")
                        }
                        VStack(alignment: .leading) {
                            Text("単元別").font(.headline)
                            Picker("分野", selection: $selectedDomain) {
                                Text("全分野").tag(nil as String?)
                                ForEach(viewModel.domainSummaries) { domain in
                                    Text(domain.name).tag(Optional(domain.id))
                                }
                            }
                            Picker("学習状況", selection: $selectedFilter) {
                                ForEach(FilterType.allCases, id: \.self) { filter in Text(filter.rawValue).tag(filter) }
                            }
                        }
                        .pickerStyle(.menu)
                        if filteredLessons.isEmpty {
                            Text("該当する単元はありません。").foregroundStyle(.secondary)
                        }
                        ForEach(filteredLessons) { summary in
                            NavigationLink(destination: LessonDetailView(lesson: viewModel.lessonData(for: summary))) {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(summary.name).font(.headline)
                                    if summary.reviewDue { Label("復習日を迎えました", systemImage: "calendar.badge.clock").font(.caption) }
                                    Text(summary.correctnessScore.map { String(format: "正答率 %.0f%%", $0 * 100) } ?? "未回答")
                                        .font(.caption).foregroundStyle(.secondary)
                                    ProgressView(value: summary.progress)
                                        .accessibilityLabel("復習の進捗")
                                }
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
                            }.buttonStyle(.plain)
                        }
                    }
                    .padding()
                }
                .refreshable { viewModel.reload() }
            }
        }
        .navigationTitle("学習進捗")
        .onAppear { viewModel.reload() }
    }

    private func metricsCard(name: String, metrics: ProgressMetrics, icon: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let icon { Label(name, systemImage: icon).font(.headline) }
            else { Text(name).font(.headline) }
            Text("回答済み \\(metrics.attemptedLessons) / \\(metrics.totalLessons) 単元")
            Text("復習完了 \\(metrics.completedLessons) / \\(metrics.totalLessons) 単元")
            ProgressView(value: metrics.completion).accessibilityLabel("復習完了率")
            Text(metrics.accuracy.map {
                String(format: "正答率 %.0f%%（%d / %d 問）", $0 * 100, metrics.correctAnswers, metrics.totalAnswers)
            } ?? "正答率：未回答")
            .font(.caption).foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct ProgressSummaryView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView { ProgressSummaryView() }
            .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
