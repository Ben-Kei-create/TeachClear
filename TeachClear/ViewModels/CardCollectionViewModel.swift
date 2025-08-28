
import Foundation
import Combine
import SwiftData // Import SwiftData

@MainActor
class CardCollectionViewModel: ObservableObject {
    @Published var allCards: [Card] = []
    @Published var unlockedCards: [Card] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let cardService: CardServiceProtocol
    private let modelContext: ModelContext // New dependency

    init(cardService: CardServiceProtocol? = nil, // Make optional
         modelContext: ModelContext // ModelContext must be injected
    ) {
        self.modelContext = modelContext
        self.cardService = cardService ?? CardService(modelContext: modelContext)
        loadCards()
    }

    func loadCards() {
        isLoading = true
        Task {
            do {
                // Fetch all cards from SwiftData
                allCards = try modelContext.fetch(FetchDescriptor<Card>()) 
                unlockedCards = allCards.filter { $0.isUnlocked }
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
                print("Error loading cards: \(error)")
            }
            isLoading = false
        }
    }
    
    // Example: Filter cards by type
    func cards(ofType type: CardType) -> [Card] {
        return allCards.filter { $0.type == type && $0.isUnlocked }
    }
}
