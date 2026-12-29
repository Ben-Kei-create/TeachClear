
import Foundation
import Combine
import SwiftData // Import SwiftData

@MainActor
class AnswerHistoryViewModel: ObservableObject {
    @Published var lessonResults: [LessonResult] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private let curriculumDataLoader: CurriculumDataLoaderProtocol // New dependency
    private let modelContext: ModelContext // New dependency
    private var allLessons: [LessonData] = [] // Will be loaded from dataLoader

    init(curriculumDataLoader: CurriculumDataLoaderProtocol = JSONCurriculumDataLoader(),
         modelContext: ModelContext // ModelContext must be injected
    ) {
        self.curriculumDataLoader = curriculumDataLoader // Assign
        self.modelContext = modelContext // Assign
        loadAnswerHistory()
    }

    func loadAnswerHistory() {
        isLoading = true
        Task {
            do {
                // Load all LessonData from SwiftData
                let loadedLessons = try modelContext.fetch(FetchDescriptor<LessonData>()) 
                self.allLessons = loadedLessons // Store all loaded lessons

                // Fetch all LessonResult from SwiftData
                let results = try modelContext.fetch(FetchDescriptor<LessonResult>()) 
                
                // Sort by last attempted date, newest first
                lessonResults = results.sorted(by: { $0.lastAttempted > $1.lastAttempted })
                errorMessage = nil
            }
            catch {
                errorMessage = error.localizedDescription
                print("Error loading answer history: \(error)")
            }
            isLoading = false
        }
    }
    
    func lessonName(for result: LessonResult) -> String {
        // Find the corresponding PhysicsLesson title using result.id (which is physicsLesson.id)
        return allLessons.first(where: { LessonIdentity.resultID(for: $0.physicsLesson.id) == result.id })?.physicsLesson.title ?? "不明なレッスン"
    }
}
