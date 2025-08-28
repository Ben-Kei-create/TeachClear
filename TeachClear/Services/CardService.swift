import Foundation
import SwiftData // Import SwiftData

protocol CardServiceProtocol {
    var allCards: [Card] { get }
    var unlockedCards: [Card] { get }
    
    func unlockCard(cardId: UUID) -> Card?
    func getCard(by id: UUID) -> Card?
    // func saveUnlockedCards() // Removed as it's handled by ModelContext
    func tryUnlockCardBasedOnPerformance(isCorrect: Bool, totalQuestions: Int) -> Card?
}

class CardService: CardServiceProtocol {
    private var _allCards: [Card] = [] // Master list of all possible cards
    
    private let modelContext: ModelContext // Injected ModelContext

    var allCards: [Card] {
        // Fetch all cards from SwiftData to get their isUnlocked status
        let fetchedCards = (try? modelContext.fetch(FetchDescriptor<Card>())) ?? []
        let unlockedCardIds = Set(fetchedCards.filter { $0.isUnlocked }.map { $0.id })
        
        return _allCards.map { card in
            var mutableCard = card
            mutableCard.isUnlocked = unlockedCardIds.contains(card.id)
            return mutableCard
        }
    }
    
    var unlockedCards: [Card] {
        return allCards.filter { $0.isUnlocked }
    }
    
    init(modelContext: ModelContext) { // ModelContext must be injected
        self.modelContext = modelContext
        loadMasterCards()
    }
    
    private func loadMasterCards() {
        // Define your master list of cards here
        // This would ideally come from a JSON file or a backend
        _allCards = [
            // Formula Cards
            Card(id: UUID(), name: "運動方程式", type: .formula, rarity: 3, imageName: nil, cardDescription: "物体に力が働くとき、その力と物体の質量、加速度の関係を示す法則。", formulaText: "F = ma"),
            Card(id: UUID(), name: "オームの法則", type: .formula, rarity: 2, imageName: nil, cardDescription: "電流、電圧、抵抗の関係を示す法則。", formulaText: "V = IR"),
            Card(id: UUID(), name: "仕事の原理", type: .formula, rarity: 2, imageName: nil, cardDescription: "仕事の大きさが、力の大きさ×移動距離で表される原理。", formulaText: "W = Fx"),
            
            // Character Cards
            Card(id: UUID(), name: "アイザック・ニュートン", type: .character, rarity: 5, imageName: "person.fill", cardDescription: "万有引力の法則や運動の3法則を発見したイギリスの物理学者。", formulaText: nil),
            Card(id: UUID(), name: "アルベルト・アインシュタイン", type: .character, rarity: 5, imageName: "person.fill.and.arrow.left.and.right", cardDescription: "相対性理論を提唱したドイツ生まれの理論物理学者。", formulaText: nil),
            
            // Element Cards
            Card(id: UUID(), name: "水素", type: .element, rarity: 1, imageName: "h.circle.fill", cardDescription: "原子番号1の元素。宇宙で最も豊富に存在する。", formulaText: nil),
            Card(id: UUID(), name: "酸素", type: .element, rarity: 2, imageName: "o.circle.fill", cardDescription: "原子番号8の元素。地球の大気の約21%を占める。", formulaText: nil),
            
            // Event Cards
            Card(id: UUID(), name: "初学習達成！", type: .event, rarity: 1, imageName: "star.fill", cardDescription: "最初のレッスンを完了しました！", formulaText: nil),
            Card(id: UUID(), name: "連続学習ボーナス", type: .event, rarity: 2, imageName: "calendar.badge.plus", cardDescription: "3日連続で学習しました！", formulaText: nil)
        ]
        
        // Insert master cards into SwiftData if they don't exist
        Task { @MainActor in // Ensure this runs on main actor
            for card in _allCards {
                let cardId = card.id
                let predicate = #Predicate<Card> { cardEntity in
                    cardEntity.id == cardId
                }
                if (try? modelContext.fetch(FetchDescriptor(predicate: predicate)))?.first == nil {
                    modelContext.insert(card)
                }
            }
            do {
                try modelContext.save()
            } catch {
                print("Failed to save master cards to SwiftData: \(error.localizedDescription)")
            }
        }
    }
    
    // This method is no longer needed as cards are managed by SwiftData
    // func saveUnlockedCards() { } // Removed
    
    func unlockCard(cardId: UUID) -> Card? {
        // Fetch the card from SwiftData, mark as unlocked, and save
        let predicate = #Predicate<Card> { cardEntity in
            cardEntity.id == cardId
        }
        if let cardToUnlock = (try? modelContext.fetch(FetchDescriptor(predicate: predicate)))?.first {
            if !cardToUnlock.isUnlocked {
                cardToUnlock.isUnlocked = true
                do {
                    try modelContext.save()
                    return cardToUnlock
                } catch {
                    print("Failed to unlock card in SwiftData: \(error.localizedDescription)")
                }
            }
        }
        return nil
    }
    
    func getCard(by id: UUID) -> Card? {
        let predicate = #Predicate<Card> { cardEntity in
            cardEntity.id == id
        }
        return (try? modelContext.fetch(FetchDescriptor(predicate: predicate)))?.first
    }
    
    // --- Acquisition Logic (Example) ---
    func tryUnlockRandomCard() -> Card? {
        // Simple logic: try to unlock a random common card if not all common cards are unlocked
        let commonCards = _allCards.filter { $0.rarity == 1 && !($0.isUnlocked) } // Filter by isUnlocked status from _allCards
        if let cardToUnlock = commonCards.randomElement() {
            return unlockCard(cardId: cardToUnlock.id)
        }
        return nil
    }
    
    func tryUnlockCardBasedOnPerformance(isCorrect: Bool, totalQuestions: Int) -> Card? {
        // More complex logic based on performance
        if isCorrect && totalQuestions > 0 && totalQuestions % 2 == 0 { // Example: every 2 correct answers
            return tryUnlockRandomCard() // For now, just unlock a random common card
        }
        return nil
    }
}
