import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: HomeViewModel?

    var body: some View {
        Group {
            if let viewModel = viewModel {
                ScrollView {
                    VStack(alignment: .leading, spacing: 32) {
                        
                        // Review Section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("復習が必要なレッスン")
                                .font(.title)
                                .fontWeight(.heavy)
                                .padding(.horizontal)

                            if viewModel.lessonsDueToday.isEmpty {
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
                            Text("すべてのレッスン")
                                .font(.title)
                                .fontWeight(.heavy)
                                .padding(.horizontal)

                            ForEach(viewModel.lessons) { lesson in
                                NavigationLink(destination: LessonDetailView(lesson: lesson, onCompleteReview: {
                                    viewModel.completeReview(for: lesson.id)
                                })) {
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
            } else {
                ProgressView("Loading...")
            }
        }
        .onAppear {
            if viewModel == nil {
                self.viewModel = HomeViewModel(modelContext: modelContext)
            }
            viewModel?.loadLessons()
        }
    }
}

struct HomeView_Previews: PreviewProvider {
    static var previews: some View {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        do {
            let container = try ModelContainer(for: LessonData.self, configurations: config)
            return HomeView()
                .modelContainer(container)
        } catch {
            fatalError("Failed to create ModelContainer for preview: \(error)")
        }
    }
}
