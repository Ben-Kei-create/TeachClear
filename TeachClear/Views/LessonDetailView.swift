import SwiftUI
import SwiftData

struct LessonDetailView: View {
    let lesson: LessonData
    @Query private var storedLessons: [LessonData]
    @State private var prerequisiteNames: [String: String] = [:]
    @Environment(\.modelContext) private var modelContext
    @State private var coverage: QuestionCoverage?
    @State private var coverageUnavailable = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                Text(lesson.physicsLesson.title) // Changed from lesson.name
                    .font(.largeTitle)
                    .fontWeight(.bold)

                // Progress Section
                VStack(alignment: .leading) {
                    ProgressView(value: lesson.progress)
                        .progressViewStyle(LinearProgressViewStyle(tint: .accentColor))
                    Text(String(format: "進捗: %.0f%%", lesson.progress * 100))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                if let coverage {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("確認問題の記録", systemImage: "checklist").font(.headline)
                        Text("最新回答で正解：\(coverage.correct) / \(coverage.total) 問")
                            .font(.subheadline.bold())
                        Text("回答済み：\(coverage.attempted) 問・未回答：\(coverage.total - coverage.attempted) 問")
                            .font(.caption).foregroundStyle(.secondary)
                        ProgressView(value: Double(coverage.correct), total: Double(max(1, coverage.total)))
                            .accessibilityLabel("最新回答で正解した確認問題")
                            .accessibilityValue("\(coverage.correct) / \(coverage.total) 問")
                        Text("個別記録のみの集計です。復習の進捗や単元全体の習熟度とは異なります。")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                } else if coverageUnavailable {
                    Text("確認問題の記録を読み込めませんでした。")
                        .font(.caption).foregroundStyle(.secondary)
                }

                // Description
                // Fixed: Use lessonDescription instead of description
                if let description = lesson.physicsLesson.lessonDescription {
                    Text(description)
                        .font(.body)
                }
                
                if let guide = LessonGuide.catalog[lesson.physicsLesson.id] {
                    VStack(alignment: .leading, spacing: 12) {
                        Label("学習目標", systemImage: "target").font(.headline)
                        Text(guide.objective)
                        Divider()
                        Label("基本の考え方", systemImage: "lightbulb").font(.headline)
                        Text(guide.principle)
                        if let formula = guide.formula {
                            Text(formula)
                                .font(.headline.monospaced())
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.accentColor.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
                                .accessibilityLabel("関係式：" + formula)
                        }
                        Text("成立条件・注意点").font(.headline)
                        Text(guide.conditions).foregroundStyle(.secondary)
                        if !guide.prerequisites.isEmpty {
                            Divider()
                            Text("関連する基礎単元").font(.headline)
                            ForEach(guide.prerequisites, id: \.self) { id in
                                if let prerequisite = storedLessons.first(where: { $0.physicsLesson.id == id }) {
                                    NavigationLink(destination: LessonDetailView(lesson: prerequisite)) {
                                        Label(prerequisite.name, systemImage: "book")
                                    }
                                } else if let name = prerequisiteNames[id] {
                                    Label(name, systemImage: "book")
                                }
                            }
                            Text("前提単元は推奨です。学習順は自由に選べます。")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
                }

                Spacer(minLength: 12)

                // Action Buttons
                // This should navigate to the ChatView
                NavigationLink(destination: ChatView(lesson: lesson)) {
                    Text("レッスンを開始")
                        .fontWeight(.bold)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                }

                .accessibilityIdentifier("lesson.start")

                NavigationLink(destination: NotesView(lesson: lesson.physicsLesson)) {
                    Label("授業ノートを開く", systemImage: "book.closed")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.bordered)

                Text("正解した初回学習と予定された復習で進捗が上がります。最終復習は現行の確認問題すべてで最新回答が正解になると完了します。復習日より前の繰り返しで進捗は増えません。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

            }
            .padding()
        }
        .navigationTitle(lesson.physicsLesson.title) // Changed from lesson.name
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            let id = lesson.physicsLesson.id
            let questions = Set((OfflinePhysicsTutorService.questionBank[id] ?? []).map(\.question))
            let descriptor = FetchDescriptor<PracticeAttempt>(predicate: #Predicate { $0.topicID == id })
            do {
                coverage = QuestionCoverage.measure(questions: questions, attempts: try modelContext.fetch(descriptor))
                coverageUnavailable = false
            } catch {
                coverage = nil
                coverageUnavailable = true
            }
        }
        .task {
            if let domains = try? await JSONCurriculumDataLoader().loadCurriculum() {
                prerequisiteNames = Dictionary(uniqueKeysWithValues: domains.flatMap(\.units).flatMap(\.lessons).map { ($0.id, $0.title) })
            }
        }
    }
}

struct LessonDetailView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            LessonDetailView(lesson: MockData.initialLessons[0])
        }
        .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
