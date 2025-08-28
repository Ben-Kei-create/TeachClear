import Foundation
import SwiftData // Import SwiftData

protocol PersistenceServiceProtocol {
    func saveLessonResult(_ result: LessonResult) async
    func loadLessonResult(for lessonId: String) async -> LessonResult? // lessonId is String now
    func loadAllLessonResults() async -> [LessonResult] // New method
    
    func saveCard(_ card: Card) async
    func loadCard(for cardId: UUID) async -> Card?
    func loadAllCards() async -> [Card]
}

class SwiftDataPersistenceService: PersistenceServiceProtocol {
    private let modelContext: ModelContext // Injected ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    func saveLessonResult(_ result: LessonResult) async {
        // Check if the result already exists and update it, or insert new
        let resultId = result.id
        let predicate = #Predicate<LessonResult> { lessonResult in
            lessonResult.id == resultId
        }
        if let existingResult = (try? modelContext.fetch(FetchDescriptor(predicate: predicate)))?.first {
            existingResult.correctAnswers = result.correctAnswers
            existingResult.totalQuestions = result.totalQuestions
            existingResult.lastAttempted = result.lastAttempted
        } else {
            modelContext.insert(result);
        }
        do {
            try modelContext.save()
        } catch {
            print("Failed to save lesson result to SwiftData: \(error.localizedDescription)")
        }
    }

    func loadLessonResult(for lessonId: String) async -> LessonResult? { // lessonId is String now
        // Convert String to UUID for predicate
        guard let uuid = UUID(uuidString: lessonId) else { return nil }
        let predicate = #Predicate<LessonResult> { lessonResult in
            lessonResult.id == uuid
        }
        return (try? modelContext.fetch(FetchDescriptor(predicate: predicate)))?.first
    }
    
    func loadAllLessonResults() async -> [LessonResult] {
        return (try? modelContext.fetch(FetchDescriptor<LessonResult>())) ?? []
    }

    func saveCard(_ card: Card) async {
        let cardId = card.id
        let predicate = #Predicate<Card> { cardEntity in
            cardEntity.id == cardId
        }
        if let existingCard = (try? modelContext.fetch(FetchDescriptor(predicate: predicate)))?.first {
            existingCard.isUnlocked = card.isUnlocked
            existingCard.name = card.name // Update other properties
            existingCard.type = card.type
            existingCard.rarity = card.rarity
            existingCard.imageName = card.imageName
            existingCard.cardDescription = card.cardDescription
            existingCard.formulaText = card.formulaText
        } else {
            modelContext.insert(card);
        }
        do {
            try modelContext.save()
        } catch {
            print("Failed to save card to SwiftData: \(error.localizedDescription)")
        }
    }

    func loadCard(for cardId: UUID) async -> Card? {
        let predicate = #Predicate<Card> { cardEntity in
            cardEntity.id == cardId
        }
        return (try? modelContext.fetch(FetchDescriptor(predicate: predicate)))?.first
    }
    
    func loadAllCards() async -> [Card] {
        return (try? modelContext.fetch(FetchDescriptor<Card>())) ?? []
    }
}
