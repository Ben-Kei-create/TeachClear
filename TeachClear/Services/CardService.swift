import Foundation
import SwiftData

@MainActor
protocol CardServiceProtocol {
    var allCards: [Card] { get }
    var unlockedCards: [Card] { get }
    func unlockCard(cardId: UUID) -> Card?
    func getCard(by id: UUID) -> Card?
    func refreshEarnedCards() throws -> [Card]
}

/// Deterministic learning rewards. Existing card rows are kept; unlocked legacy names
/// are carried forward to stable catalog identities without deleting historical data.
@MainActor
class CardService: CardServiceProtocol {
    private let modelContext: ModelContext

    struct Definition {
        let key: String
        let name: String
        let type: CardType
        let rarity: Int
        let image: String?
        let description: String
        let formula: String?
        let requirement: String
        var id: UUID { LessonIdentity.resultID(for: "teachclear.card.\(key)") }

        func makeCard() -> Card {
            Card(id: id, name: name, type: type, rarity: rarity, imageName: image,
                 cardDescription: description, formulaText: formula)
        }
    }

    static let catalog: [Definition] = [
        .init(key: "newton_law", name: "運動方程式", type: .formula, rarity: 3, image: nil,
              description: "F は合力、m は質量、a は加速度。慣性系で質量一定の物体について成立します。単位 N、kg、m/s²。",
              formula: "ΣF = ma", requirement: "運動方程式の異なる2問に最新回答で正解"),
        .init(key: "ohm_law", name: "オームの法則", type: .formula, rarity: 2, image: nil,
              description: "V は電圧、I は電流、R は抵抗。温度等が一定のオーム性抵抗について成立します。単位 V、A、Ω。",
              formula: "V = IR", requirement: "オームの法則の異なる2問に最新回答で正解"),
        .init(key: "work", name: "仕事の原理", type: .formula, rarity: 2, image: nil,
              description: "F は一定の力、x は変位の大きさ、θ は力と変位の角度。仕事の単位は J です。",
              formula: "W = Fx cosθ", requirement: "仕事と運動エネルギーの異なる2問に最新回答で正解"),
        .init(key: "newton", name: "アイザック・ニュートン", type: .character, rarity: 5, image: "person.fill",
              description: "万有引力の法則と運動の3法則を体系化した物理学者。", formula: nil,
              requirement: "作用・反作用と運動方程式の各2問に最新回答で正解"),
        .init(key: "einstein", name: "アルベルト・アインシュタイン", type: .character, rarity: 5, image: "person.fill.and.arrow.left.and.right",
              description: "相対性理論を提唱した理論物理学者。", formula: nil, requirement: "旧カード。対応教材の追加を予定"),
        .init(key: "hydrogen", name: "水素", type: .element, rarity: 1, image: "h.circle.fill",
              description: "原子番号1の元素。宇宙で最も豊富な元素。", formula: nil, requirement: "旧カード。対応教材の追加を予定"),
        .init(key: "oxygen", name: "酸素", type: .element, rarity: 2, image: "o.circle.fill",
              description: "原子番号8の元素。地球の大気の約21%を占めます。", formula: nil, requirement: "旧カード。対応教材の追加を予定"),
        .init(key: "first_correct", name: "初学習達成！", type: .event, rarity: 1, image: "star.fill",
              description: "確認問題に初めて正解した記念。", formula: nil, requirement: "確認問題に1問正解"),
        .init(key: "three_days", name: "連続学習ボーナス", type: .event, rarity: 2, image: "calendar.badge.plus",
              description: "3日連続で確認問題に回答した記念。", formula: nil, requirement: "記録されている回答が3日連続")
    ]

    init(modelContext: ModelContext) { self.modelContext = modelContext }

    /// Keep the old rows intact, but expose only stable catalog identities.
    func synchronizeCatalog() throws -> [Card] {
        let stored = try modelContext.fetch(FetchDescriptor<Card>())
        var canonical: [Card] = []
        for definition in Self.catalog {
            let matching = stored.filter { $0.id == definition.id || ($0.name == definition.name && $0.type == definition.type) }
            let current = matching.first { $0.id == definition.id } ?? definition.makeCard()
            let existing = matching.contains { $0.id == definition.id }
            if !existing { modelContext.insert(current) }
            current.name = definition.name
            current.cardDescription = definition.description
            current.formulaText = definition.formula
            current.rarity = definition.rarity
            current.imageName = definition.image
            current.isUnlocked = matching.contains(where: \.isUnlocked)
            canonical.append(current)
        }
        do { try modelContext.save() } catch { modelContext.rollback(); throw error }
        return canonical
    }

    var allCards: [Card] { (try? synchronizeCatalog()) ?? [] }
    var unlockedCards: [Card] { allCards.filter(\.isUnlocked) }

    func unlockCard(cardId: UUID) -> Card? {
        guard let card = allCards.first(where: { $0.id == cardId }), !card.isUnlocked else { return nil }
        card.isUnlocked = true
        do { try modelContext.save(); return card } catch { modelContext.rollback(); return nil }
    }

    func getCard(by id: UUID) -> Card? { allCards.first { $0.id == id } }

    static func earnedKeys(attempts: [PracticeAttempt], results: [LessonResult], calendar: Calendar = .current) -> Set<String> {
        var keys = Set<String>()
        if results.contains(where: { $0.correctAnswers > 0 }) { keys.insert("first_correct") }
        let groups = Dictionary(grouping: attempts, by: \.topicID)
        func twoCorrect(_ topic: String) -> Bool {
            let questions = Set((OfflinePhysicsTutorService.questionBank[topic] ?? []).map(\.question))
            return QuestionCoverage.measure(questions: questions, attempts: groups[topic] ?? []).correct >= 2
        }
        if twoCorrect("newton_second_law") { keys.insert("newton_law") }
        if twoCorrect("ohms_law") { keys.insert("ohm_law") }
        if twoCorrect("work_energy") { keys.insert("work") }
        if twoCorrect("newton_second_law") && twoCorrect("action_reaction") { keys.insert("newton") }
        let days = Set(attempts.map { calendar.startOfDay(for: $0.answeredAt) })
        for day in days {
            if let before = calendar.date(byAdding: .day, value: -1, to: day),
               let earlier = calendar.date(byAdding: .day, value: -2, to: day),
               days.contains(before), days.contains(earlier) {
                keys.insert("three_days")
                break
            }
        }
        return keys
    }

    /// Reconcile earned rewards after a saved answer and when opening the collection.
    func refreshEarnedCards() throws -> [Card] {
        let cards = try synchronizeCatalog()
        let attempts = try modelContext.fetch(FetchDescriptor<PracticeAttempt>())
        let results = try modelContext.fetch(FetchDescriptor<LessonResult>())
        let earned = Self.earnedKeys(attempts: attempts, results: results)
        let earnedIDs = Set(Self.catalog.filter { earned.contains($0.key) }.map(\.id))
        let newlyUnlocked = cards.filter { earnedIDs.contains($0.id) && !$0.isUnlocked }
        for card in newlyUnlocked { card.isUnlocked = true }
        do { try modelContext.save() } catch { modelContext.rollback(); throw error }
        return newlyUnlocked
    }

    static func learningReference(for card: Card) -> CardLearningReference? {
        CardLearningReference.forCard(id: card.id)
    }

    static func requirement(for card: Card) -> String {
        catalog.first(where: { $0.id == card.id })?.requirement ?? ""
    }
}
