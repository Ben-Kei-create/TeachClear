import SwiftUI
import SwiftData

struct CurriculumView: View {
    @StateObject private var viewModel = CurriculumViewModel()
    @State private var query = ""

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        List {
            if viewModel.isLoading {
                ProgressView("カリキュラムを読み込み中...")
            } else if let error = viewModel.errorMessage {
                Text(error).foregroundStyle(.red)
                Button("再試行") { viewModel.loadCurriculum() }
            } else if isSearching {
                let matches = CurriculumSearch.search(query, domains: viewModel.domains)
                if matches.isEmpty {
                    ContentUnavailableView.search(text: query)
                } else {
                    Section("\(matches.count) 単元") {
                        ForEach(matches) { match in
                            CurriculumLessonLink(topic: match.lesson, path: match.domain.title + " / " + match.unit.title)
                        }
                    }
                }
            } else {
                Section("分野") {
                    ForEach(viewModel.domains) { domain in
                        NavigationLink(destination: UnitListView(domain: domain)) {
                            HStack {
                                Image(systemName: domain.iconName)
                                    .font(.title2)
                                    .foregroundStyle(.tint)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(domain.title).font(.headline)
                                    Text("\(domain.units.flatMap(\.lessons).count) 単元")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                Section {
                    Text("学習順は自由です。各単元には前提となる基礎単元や公式の成立条件を掲載しています。")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("カリキュラム")
        .searchable(text: $query, prompt: "単元・公式・概念を検索")
        .onAppear { viewModel.loadCurriculum() }
    }
}

struct UnitListView: View {
    let domain: PhysicsDomain

    var body: some View {
        List {
            ForEach(domain.units) { unit in
                Section(unit.title) {
                    ForEach(unit.lessons) { lesson in
                        CurriculumLessonLink(topic: lesson)
                    }
                }
            }
        }
        .navigationTitle(domain.title)
    }
}

/// Direct navigation is never gated. Existing persisted data is used when available.
struct CurriculumLessonLink: View {
    @Query private var storedLessons: [LessonData]
    @Query private var results: [LessonResult]
    let topic: PhysicsLesson
    var path: String? = nil

    private var storedLesson: LessonData? {
        storedLessons.filter { $0.physicsLesson.id == topic.id }
            .max { ($0.lastStudied ?? .distantPast) < ($1.lastStudied ?? .distantPast) }
    }

    private var hasAnswer: Bool {
        let id = LessonIdentity.resultID(for: topic.id)
        return results.contains { $0.id == id && $0.totalQuestions > 0 }
    }

    private var status: String {
        if let lesson = storedLesson, lesson.isCompleted { return "復習完了" }
        if let due = storedLesson?.nextReviewDate,
           Calendar.current.startOfDay(for: due) <= Calendar.current.startOfDay(for: Date()) { return "復習対象" }
        return hasAnswer ? "学習中" : "未回答"
    }

    var body: some View {
        NavigationLink(destination: LessonDetailView(lesson: storedLesson ?? LessonData(
            id: LessonIdentity.resultID(for: topic.id), name: topic.title, progress: 0,
            isCompleted: false, physicsLesson: topic, lastStudied: nil, reviewLevel: 0, nextReviewDate: nil))) {
            VStack(alignment: .leading, spacing: 6) {
                if let path { Text(path).font(.caption).foregroundStyle(.secondary) }
                Text(topic.title).font(.headline)
                if let formula = LessonGuide.catalog[topic.id]?.formula {
                    Text(formula).font(.subheadline.monospaced())
                        .accessibilityLabel("関係式：" + (LessonGuide.formulaReadings[topic.id] ?? formula))
                }
                if let description = topic.lessonDescription {
                    Text(description).font(.subheadline).foregroundStyle(.secondary)
                }
                Label(status, systemImage: "book.circle")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding(.vertical, 4)
        }
    }
}

struct CurriculumView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack { CurriculumView() }
            .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
