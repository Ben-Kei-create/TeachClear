import Foundation
import Combine

@MainActor
class CurriculumViewModel: ObservableObject {
    @Published var domains: [PhysicsDomain] = [] // Changed from categories
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let dataLoader: CurriculumDataLoaderProtocol // New dependency

    init(dataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader()) {
        self.dataLoader = dataLoader
    }

    func loadCurriculum() {
        guard !isLoading else { return }
        isLoading = true
        Task {
            do {
                domains = try await dataLoader.loadCurriculum()
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
                print("Error loading curriculum: \(error)")
            }
            isLoading = false
        }
    }
    
    // This method is no longer needed as units are directly within domains
    // func topics(for category: PhysicsCategory) -> [Topic] {
    //     return topicsByCategory[category.id] ?? []
    // }
}