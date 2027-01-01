
import SwiftUI
import SwiftData // Import SwiftData

struct CardCollectionView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: CardCollectionViewModel?

    var body: some View {
        Group {
            if let viewModel { CardCollectionContent(viewModel: viewModel) }
            else { ProgressView("読み込み中...") }
        }
        .navigationTitle("カードコレクション")
        .onAppear {
            if viewModel == nil { viewModel = CardCollectionViewModel(modelContext: modelContext) }
            else { viewModel?.loadCards() }
        }
    }
}

struct CardCollectionContent: View {
    @ObservedObject var viewModel: CardCollectionViewModel
    @State private var selectedCardType: CardType = .formula
    @State private var unlockedOnly = false
    @State private var curriculumTopics: [String: PhysicsLesson] = [:]
    @State private var curriculumFailed = false

    var body: some View {
        VStack {
            Text("獲得済み \(viewModel.unlockedCards.count) / \(viewModel.allCards.count)")
                .font(.headline)
            Picker("カードタイプ", selection: $selectedCardType) {
                ForEach(CardType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }
            .pickerStyle(.segmented)
            Toggle("獲得済みのみ", isOn: $unlockedOnly)
                .padding(.horizontal)
            if viewModel.isLoading { ProgressView() }
            else if let error = viewModel.errorMessage {
                Text(error).foregroundStyle(.red)
                Button("再試行") { viewModel.loadCards() }
            } else {
                List {
                    ForEach(viewModel.cards(ofType: selectedCardType).filter { !unlockedOnly || $0.isUnlocked }) { card in
                        VStack(alignment: .leading, spacing: 8) {
                            Label(card.name, systemImage: card.isUnlocked ? "checkmark.seal.fill" : "lock")
                                .font(.headline)
                            if card.isUnlocked {
                                if let formula = card.formulaText { Text(formula).font(.title3.monospaced()) }
                                Text(card.cardDescription)
                                if let example = CardService.learningReference(for: card)?.workedExample {
                                    Text("計算例").font(.subheadline.bold())
                                    Text(example).font(.subheadline)
                                }
                            } else {
                                Text(CardService.requirement(for: card)).foregroundStyle(.secondary)
                            }
                            if let reference = CardService.learningReference(for: card) {
                                Divider()
                                Text("関連単元").font(.caption.bold())
                                ForEach(reference.topicIDs, id: \.self) { id in
                                    if let topic = curriculumTopics[id] {
                                        CurriculumLessonLink(topic: topic)
                                            .buttonStyle(.borderless)
                                            .accessibilityIdentifier("card.lesson." + id)
                                    }
                                }
                                if curriculumFailed {
                                    Text("関連単元を読み込めませんでした。").font(.caption).foregroundStyle(.secondary)
                                    Button("再試行") { Task { await loadCurriculum() } }
                                }
                            }
                        }
                        .padding(.vertical, 8)
                    }
                }
                .refreshable { viewModel.loadCards() }
            }
        }
        .padding(.top)
        .task { await loadCurriculum() }
    }

    private func loadCurriculum() async {
        do {
            let domains = try await JSONCurriculumDataLoader().loadCurriculum()
            let topics = domains.flatMap(\.units).flatMap(\.lessons)
            curriculumTopics = Dictionary(uniqueKeysWithValues: topics.map { ($0.id, $0) })
            curriculumFailed = false
        } catch {
            curriculumFailed = true
        }
    }
}

struct CardView: View { // Updated CardView struct
    let card: Card // Changed from RewardCard
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.white)
                .shadow(radius: 4)
            
            VStack {
                Spacer()
                if let imageName = card.imageName {
                    Image(systemName: imageName) // Use systemName for SF Symbols
                        .resizable()
                        .scaledToFit()
                        .frame(height: 120)
                } else if let formula = card.formulaText {
                    Text(formula)
                        .font(.system(size: 32, weight: .bold))
                        .multilineTextAlignment(.center)
                        .padding()
                }
                Spacer()
                Text(card.cardDescription)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 4)
                    .padding(.bottom, 8)
            }
            
            Circle()
                .fill(colorForType(card.type))
                .frame(width: 20, height: 20)
                .padding(8)
        }
        .frame(width: 150, height: 220)
    }
    
    func colorForType(_ type: CardType) -> Color {
        switch type {
        case .formula: return .blue
        case .character: return .red
        case .event: return .green
        case .element: return .yellow
        }
    }
}

struct CardCollectionView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            CardCollectionView()
        }
        .modelContainer(for: [LessonData.self, LessonResult.self, Card.self, PracticeAttempt.self], inMemory: true)
    }
}
