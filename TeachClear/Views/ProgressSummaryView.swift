import SwiftUI
import SwiftData

struct ProgressSummaryView: View {
    @Environment(\.modelContext) private var modelContext
    
    var body: some View {
        ProgressSummaryContent()
            .environmentObject(ProgressViewModel(modelContext: modelContext))
    }
}

struct ProgressSummaryContent: View {
    @EnvironmentObject var viewModel: ProgressViewModel
    @State private var selectedFilter: FilterType = .all
    
    enum FilterType: String, CaseIterable {
        case all = "全体"
        case inProgress = "未完了"
        case completed = "完了"
        case hasScore = "スコアあり" // New filter
    }
    
    var filteredLessons: [LessonSummary] {
        var lessonsToFilter = viewModel.lessonSummaries
        
        switch selectedFilter {
        case .all:
            break // No additional filtering
        case .inProgress:
            lessonsToFilter = lessonsToFilter.filter { $0.progress < 1.0 }
        case .completed:
            lessonsToFilter = lessonsToFilter.filter { $0.progress >= 1.0 }
        case .hasScore:
            lessonsToFilter = lessonsToFilter.filter { $0.correctnessScore != nil }
        }
        return lessonsToFilter
    }

    var body: some View {
        VStack {
            if viewModel.isLoading {
                ProgressView("データを読み込み中...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let errorMessage = viewModel.errorMessage {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    Text("エラー: \(errorMessage)")
                        .foregroundColor(.red)
                        .multilineTextAlignment(.center)
                    Button("再試行") {
                        viewModel.reload()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        // Overall Summary Card
                        VStack(spacing: 10) {
                            Text("全体の学習進捗")
                                .font(.headline)
                            
                            HStack {
                                VStack {
                                    Text("完了率")
                                        .font(.subheadline)
                                    Text(String(format: "%.0f%%", viewModel.overallCompletion * 100))
                                        .font(.title2)
                                        .fontWeight(.bold)
                                }
                                Spacer() // Add Spacer to push content apart
                                VStack {
                                    Text("平均正答率")
                                        .font(.subheadline)
                                    Text(String(format: "%.0f%%", viewModel.overallCorrectness * 100))
                                        .font(.title2)
                                        .fontWeight(.bold)
                                }
                            }
                            ProgressView(value: viewModel.overallCompletion)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(.thinMaterial)
                        .cornerRadius(12)
                        .padding(.horizontal)

                        // Link to Answer History
                        NavigationLink(destination: AnswerHistoryView()) {
                            HStack {
                                Image(systemName: "list.bullet.rectangle.portrait.fill")
                                Text("回答履歴を見る")
                                Spacer()
                                Image(systemName: "chevron.right")
                            }
                            .padding()
                            .background(Color.accentColor.opacity(0.1))
                            .cornerRadius(10)
                        }
                        .padding(.horizontal)

                        // Filter Picker
                        Picker("フィルタ", selection: $selectedFilter) {
                            ForEach(FilterType.allCases, id: \.self) { filter in
                                Text(filter.rawValue).tag(filter)
                            }
                        }
                        .pickerStyle(SegmentedPickerStyle())
                        .padding(.horizontal)

                        // Lesson List
                        LazyVStack(spacing: 8) {
                            if filteredLessons.isEmpty {
                                VStack {
                                    Image(systemName: "doc.text")
                                        .font(.largeTitle)
                                        .foregroundColor(.gray)
                                    Text("該当するレッスンがありません")
                                        .foregroundColor(.secondary)
                                }
                                .padding()
                            } else {
                                ForEach(filteredLessons) { summary in
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(summary.name)
                                                .font(.headline)
                                            
                                            HStack {
                                                Text("進捗: \(String(format: "%.0f%%", summary.progress * 100))")
                                                    .font(.caption)
                                                    .foregroundColor(.secondary)
                                                
                                                Spacer()
                                                
                                                if let score = summary.correctnessScore {
                                                    Text("正答率: \(String(format: "%.0f%%", score * 100))")
                                                        .font(.caption)
                                                        .foregroundColor(.secondary)
                                                } else {
                                                    Text("正答率: N/A")
                                                        .font(.caption)
                                                        .foregroundColor(.secondary)
                                                }
                                            }
                                        }
                                        
                                        Spacer()
                                        
                                        ProgressView(value: summary.progress)
                                            .frame(width: 60)
                                    }
                                    .padding()
                                    .background(.regularMaterial)
                                    .cornerRadius(8)
                                    .padding(.horizontal)
                                }
                            }
                        }
                    }
                }
                .refreshable {
                    viewModel.reload()
                }
            }
        }
        .navigationTitle("学習進捗")
        .onAppear {
            viewModel.reload()
        }
    }
}

struct ProgressSummaryView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            ProgressSummaryView()
        }
        .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self])
    }
}
