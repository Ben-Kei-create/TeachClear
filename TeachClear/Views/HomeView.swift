import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: HomeViewModel?

    var body: some View {
        Group {
            if let viewModel = viewModel {
                HomeContentView(viewModel: viewModel)
            } else {
                ProgressView("読み込み中...")
            }
        }
        .onAppear {
            if viewModel == nil {
                self.viewModel = HomeViewModel(modelContext: modelContext)
            } else {
                viewModel?.loadLessons()
            }
        }
    }
}

struct HomeContentView: View {
    @ObservedObject var viewModel: HomeViewModel

    private func recommendationReason(_ reason: StudyRecommendation.Reason) -> String {
        switch reason {
        case .dueReview: return "復習予定日を迎えています。"
        case .firstPractice: return "基本単元から、新しい内容に進んでみましょう。"
        case .reinforce: return "これまでの正答率をもとに、もう一度練習する候補です。"
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {

                if !viewModel.isLoading && viewModel.errorMessage == nil {
                    if let choice = viewModel.recommendation, let lesson = viewModel.recommendedLesson {
                        VStack(alignment: .leading, spacing: 12) {
                            Label("次のおすすめ", systemImage: "sparkles").font(.headline)
                            Text(lesson.physicsLesson.title).font(.title2.bold())
                            Text(recommendationReason(choice.reason)).font(.subheadline).foregroundStyle(.secondary)
                            NavigationLink(destination: LessonDetailView(lesson: lesson)) {
                                Label("学習を開く", systemImage: "arrow.right.circle.fill")
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                            .accessibilityIdentifier("home.recommendation.open")
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    }
                    if let week = viewModel.weeklyPractice {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("最近7日間の確認問題").font(.headline)
                            Text("\(week.answers) 問").font(.title2.bold())
                            Text("回答した日：\(week.activeDays) / 7日")
                                .font(.subheadline)
                                .accessibilityIdentifier("home.week.activeDays")
                            Text("正解：\(week.correctAnswers) / \(week.answers) 問  ・  回答した単元：\(week.topics)")
                                .font(.subheadline)
                                .accessibilityIdentifier("home.week.results")
                            if week.accuracy == nil {
                                Text("まだ個別の回答記録がありません。").font(.caption).foregroundStyle(.secondary)
                            }
                            HStack(alignment: .bottom, spacing: 6) {
                                ForEach(week.days) { day in
                                    VStack(spacing: 4) {
                                        Text("\(day.attempts)").font(.caption2)
                                        RoundedRectangle(cornerRadius: 4)
                                            .fill(Color.accentColor.opacity(day.attempts == 0 ? 0.15 : 0.85))
                                            .frame(height: max(3, CGFloat(day.attempts) / CGFloat(max(1, week.days.map(\.attempts).max() ?? 1)) * 46))
                                        Text(day.day.formatted(.dateTime.day())).font(.caption2)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .accessibilityElement(children: .ignore)
                                    .accessibilityLabel("\(day.day.formatted(date: .abbreviated, time: .omitted))、\(day.attempts) 問")
                                }
                            }
                            Text("個別の採点記録だけを集計。繰り返し解答も含み、学習時間・セッション数・習熟度ではありません。").font(.caption).foregroundStyle(.secondary)
                        }
                        .padding()
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal)
                    }
                }

                NavigationLink(destination: NotebookIndexView()) {
                    Label("保存したノートを探す", systemImage: "book.closed")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)
                .padding(.horizontal)
                .accessibilityIdentifier("home.notebook.open")

                // Review Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("復習が必要なレッスン")
                        .font(.title)
                        .fontWeight(.heavy)
                        .padding(.horizontal)

                    if viewModel.isLoading {
                        ProgressView("読み込み中").padding(.horizontal)
                    } else if let error = viewModel.errorMessage {
                        Text(error).foregroundStyle(.red).padding(.horizontal)
                    } else if viewModel.lessonsDueToday.isEmpty {
                        Text("今日は復習はありません。素晴らしい！")
                            .foregroundColor(.secondary)
                            .padding(.horizontal)
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 16) {
                                ForEach(viewModel.lessonsDueToday) { lesson in
                                    NavigationLink(destination: ReviewIntroView(lesson: lesson)) {
                                        LessonCellView(lesson: lesson)
                                            .frame(width: 300)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                }

                // All Lessons Section
                VStack(alignment: .leading, spacing: 16) {
                    Text("学習したレッスン")
                        .font(.title)
                        .fontWeight(.heavy)
                        .padding(.horizontal)

                    ForEach(viewModel.lessons) { lesson in
                        NavigationLink(destination: LessonDetailView(lesson: lesson)) {
                            LessonCellView(lesson: lesson)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .padding(.horizontal)
                    }
                }

                // Link to Curriculum View
                NavigationLink(destination: CurriculumView()) {
                    HStack {
                        Spacer()
                        Text("すべての単元を見る")
                            .font(.headline)
                            .foregroundColor(.accentColor)
                        Image(systemName: "arrow.right.circle.fill")
                            .foregroundColor(.accentColor)
                        Spacer()
                    }
                    .padding()
                    .background(Color.accentColor.opacity(0.1))
                    .cornerRadius(10)
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .refreshable { viewModel.loadLessons() }
        .onAppear { viewModel.loadLessons() }
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(for: LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self, configurations: config)
            return HomeView()
                .modelContainer(container)
        } catch {
            fatalError("Failed to create ModelContainer for preview: \(error)")
        }
    }
}
