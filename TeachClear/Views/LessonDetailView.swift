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
                                .accessibilityLabel("関係式：" + (LessonGuide.formulaReadings[lesson.physicsLesson.id] ?? formula))
                                .accessibilityIdentifier("lesson.formula")
                            if let reading = LessonGuide.formulaReadings[lesson.physicsLesson.id] {
                                Text(reading).font(.subheadline)
                                    .accessibilityHidden(true)
                            }
                        }
                        if let diagrams = ForceDiagram.catalog[lesson.physicsLesson.id] {
                            ForEach(diagrams.indices, id: \.self) { index in
                                ForceDiagramView(diagram: diagrams[index])
                            }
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

                if let prompt = ReasoningPrompt.catalog[lesson.physicsLesson.id] {
                    ReasoningPromptView(prompt: prompt)
                }

                Spacer(minLength: 12)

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
        // Keep practice reachable while reading the guide or returning from a
        // question. Safe-area inset reserves layout space instead of overlaying text.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            NavigationLink(destination: ChatView(lesson: lesson)) {
                Label("レッスンを開始", systemImage: "arrow.right.circle.fill")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .accessibilityIdentifier("lesson.start")
            .padding(.horizontal)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(.regularMaterial)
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

/// A deliberate think-first reveal. No automatic judgment or progress award.
struct ReasoningPromptView: View {
    let prompt: ReasoningPrompt
    @State private var revealed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("自分の言葉で説明", systemImage: "text.bubble").font(.headline)
            Text(prompt.situation)
            Text("まず理由を考え、説明と照らし合わせよう。採点・記録はしません。")
                .font(.caption).foregroundStyle(.secondary)
            Button(revealed ? "説明を隠す" : "考え方を確認") { revealed.toggle() }
                .buttonStyle(.bordered)
                .accessibilityIdentifier("lesson.reasoning.reveal")
            if revealed {
                Text(prompt.explanation)
                    .accessibilityIdentifier("lesson.reasoning.explanation")
                Text("自分の説明に含めたか確認").font(.subheadline.bold())
                ForEach(prompt.checkpoints, id: \.self) { point in
                    Label(point, systemImage: "circle")
                }
                .font(.subheadline)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Labels remain readable at large text sizes; arrow geometry is decorative.
struct ForceDiagramView: View {
    let diagram: ForceDiagram

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("図で考える", systemImage: "arrow.left.and.right").font(.headline)
                .accessibilityIdentifier("lesson.forceDiagram")
            Text(diagram.title).font(.subheadline.bold())
            Text("同じ物体の水平力。右を正とした模式図です。")
                .font(.caption).foregroundStyle(.secondary)
            forceRow("力1", value: diagram.first)
            forceRow("力2", value: diagram.second)
            Divider()
            forceRow("合力", value: diagram.resultant)
            Text(diagram.explanation).font(.caption)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
    }

    private func forceRow(_ title: String, value: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title + "：" + diagram.directionText(value)).font(.caption)
            GeometryReader { proxy in
                // All arrows originate at the same horizontal reference point.
                let center = proxy.size.width / 2
                let length = max(0, center - 5) * CGFloat(abs(value)) / CGFloat(diagram.scale)
                Path { path in
                    if value != 0 {
                        let sign: CGFloat = value > 0 ? 1 : -1
                        let end = center + sign * length
                        path.move(to: CGPoint(x: center, y: 10))
                        path.addLine(to: CGPoint(x: end, y: 10))
                        let head = min(length, 6)
                        path.move(to: CGPoint(x: end - sign * head, y: 5))
                        path.addLine(to: CGPoint(x: end, y: 10))
                        path.addLine(to: CGPoint(x: end - sign * head, y: 15))
                    }
                }
                .stroke(Color.primary, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                .overlay(alignment: .center) {
                    Circle().fill(Color.primary).frame(width: 4, height: 4)
                }
            }
            .frame(height: 20)
            .accessibilityHidden(true)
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
