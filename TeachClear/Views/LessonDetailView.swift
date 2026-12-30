import SwiftUI
import SwiftData

struct LessonDetailView: View {
    let lesson: LessonData
    @Query private var storedLessons: [LessonData]
    @State private var prerequisiteNames: [String: String] = [:]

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

                Text("正解した初回学習と予定された復習で進捗が上がります。繰り返し解いても、復習日より前には進捗は増えません。")
                    .font(.footnote)
                    .foregroundStyle(.secondary)

            }
            .padding()
        }
        .navigationTitle(lesson.physicsLesson.title) // Changed from lesson.name
        .navigationBarTitleDisplayMode(.inline)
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
