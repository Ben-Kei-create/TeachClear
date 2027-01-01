import Foundation
import SwiftData

@MainActor
protocol PersistenceServiceProtocol {
    func saveLessonResult(_ result: LessonResult) async throws
    func loadLessonResult(for lessonId: String) async throws -> LessonResult?
    func loadAllLessonResults() async throws -> [LessonResult]
    func saveCard(_ card: Card) async throws
    func loadCard(for cardId: UUID) async throws -> Card?
    func loadAllCards() async throws -> [Card]
}

/// Fetch failures are not equivalent to empty stores. Propagate errors and roll back
/// failed writes rather than accidentally inserting duplicates or displaying zero data.
@MainActor
final class SwiftDataPersistenceService: PersistenceServiceProtocol {
    private let modelContext: ModelContext
    private let save: () throws -> Void

    init(modelContext: ModelContext, save: (() throws -> Void)? = nil) {
        self.modelContext = modelContext
        self.save = save ?? { try modelContext.save() }
    }

    private func commit() throws {
        do { try save() }
        catch { modelContext.rollback(); throw error }
    }

    func saveLessonResult(_ result: LessonResult) async throws {
        let id = result.id
        let descriptor = FetchDescriptor<LessonResult>(predicate: #Predicate { $0.id == id })
        if let existing = try modelContext.fetch(descriptor).max(by: { $0.lastAttempted < $1.lastAttempted }) {
            existing.correctAnswers = result.correctAnswers
            existing.totalQuestions = result.totalQuestions
            existing.lastAttempted = result.lastAttempted
        } else {
            modelContext.insert(result)
        }
        try commit()
    }

    func loadLessonResult(for lessonId: String) async throws -> LessonResult? {
        let id = LessonIdentity.resultID(for: lessonId)
        let descriptor = FetchDescriptor<LessonResult>(predicate: #Predicate { $0.id == id })
        return try modelContext.fetch(descriptor).max(by: { $0.lastAttempted < $1.lastAttempted })
    }

    func loadAllLessonResults() async throws -> [LessonResult] {
        try modelContext.fetch(FetchDescriptor<LessonResult>())
    }

    func saveCard(_ card: Card) async throws {
        let id = card.id
        let descriptor = FetchDescriptor<Card>(predicate: #Predicate { $0.id == id })
        let matching = try modelContext.fetch(descriptor)
        if let existing = matching.first {
            // Never revoke a previously earned unlock by saving stale metadata.
            existing.isUnlocked = card.isUnlocked || matching.contains(where: \.isUnlocked)
            existing.name = card.name
            existing.type = card.type
            existing.rarity = card.rarity
            existing.imageName = card.imageName
            existing.cardDescription = card.cardDescription
            existing.formulaText = card.formulaText
        } else {
            modelContext.insert(card)
        }
        try commit()
    }

    func loadCard(for cardId: UUID) async throws -> Card? {
        let descriptor = FetchDescriptor<Card>(predicate: #Predicate { $0.id == cardId })
        let matching = try modelContext.fetch(descriptor)
        return matching.first(where: \.isUnlocked) ?? matching.first
    }

    func loadAllCards() async throws -> [Card] {
        try modelContext.fetch(FetchDescriptor<Card>())
    }
}
